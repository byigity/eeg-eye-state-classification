"""Small, data-free tests for EDF assembly and independent prediction code."""
import tempfile
import unittest
from pathlib import Path
import sys
import numpy as np
from scipy.io import savemat
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
from prepare_data import read_edf
from generate_reference import features, predictions

class ReproductionTests(unittest.TestCase):
    def test_edf_channel_order_scaling(self):
        def field(values, width):
            return b"".join(str(v).encode("ascii").ljust(width) for v in values)
        labels = ["O2.", "Oz.", "O1."] + [f"C{i:02d}" for i in range(61)] + ["EDF Annotations"]
        count = 65
        header = (field(["0"],8) + field(["synthetic"],80) + field(["synthetic"],80)
            + field(["01.01.00"],8) + field(["00.00.00"],8) + field([256+count*256],8)
            + field(["EDF+C"],44) + field([60],8) + field([1],8) + field([count],4))
        header += (field(labels,16) + field([""]*count,80) + field(["uV"]*64+[""],8)
            + field([-32768]*count,8) + field([32767]*count,8)
            + field([-32768]*count,8) + field([32767]*count,8)
            + field([""]*count,80) + field([160]*64+[8],8) + field([""]*count,32))
        payload = np.zeros((60,64*160+8),dtype="<i2")
        payload[:,:160] = 20
        payload[:,160:320] = 10
        payload[:,320:480] = 30
        with tempfile.TemporaryDirectory() as d:
            path = Path(d)/"synthetic.edf"
            path.write_bytes(header + payload.tobytes())
            arr = read_edf(path)
            self.assertEqual(arr.shape,(9600,3))
            np.testing.assert_array_equal(arr,np.tile([30,10,20],(9600,1)))

    def test_reference_synthetic(self):
        t = np.arange(9600) / 160
        eeg = np.empty((9600,3,40))
        for r in range(40):
            for c in range(3):
                eeg[:,c,r]=(1+5*(r%2))*np.sin(2*np.pi*10*t)+np.sin(2*np.pi*6*t)+np.sin(2*np.pi*20*t)
        with tempfile.TemporaryDirectory() as d:
            path=Path(d)/"synthetic.mat"
            savemat(path,{"eeg":eeg,"fs":160})
            x=features(path)
            self.assertEqual(x.shape,(560,16))
            ids,y,p,hold=predictions(x,x)
            self.assertEqual(p.shape,(560,5))
            self.assertEqual(hold.shape,(560,))
            self.assertEqual(int((p[:,2]==y).sum()),560)
            self.assertEqual(int((hold==y).sum()),560)

if __name__=="__main__":
    unittest.main()
