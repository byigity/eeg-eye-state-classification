"""Offline signal and failure-path checks using synthetic input only."""
import sys
import tempfile
import unittest
from pathlib import Path
import numpy as np
from scipy.io import savemat

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts'))
from generate_reference import features, knn
from verify import validate


class ExtraChecks(unittest.TestCase):
    def test_alpha_tone(self):
        t = np.arange(9600) / 160
        eeg = np.broadcast_to(np.sin(2*np.pi*10*t)[:,None,None], (9600,3,40))
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)/'synthetic.mat'
            savemat(path, dict(fs=160.,eeg=eeg))
            x = features(path)
        self.assertGreater(x[:,10:13].min(), 0.999)
        np.testing.assert_allclose(x[:,7:10]+x[:,10:13]+x[:,13:16], 1, atol=1e-12)

    def test_constant_column(self):
        x = np.column_stack((np.arange(10),np.ones(10)))
        labels = np.repeat([0,1],5)
        self.assertEqual(knn(x,labels,np.array([[1.,1.],[8.,1.]])).tolist(), [0,1])

    def test_reject_wrong_subject_order(self):
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            for name, subject in [('kontrol.csv',1),('alfa3.csv',2)]:
                (folder/name).write_text(f'id,true,prediction\n{subject},0,0\n{subject},1,0\n')
            with self.assertRaisesRegex(ValueError, 'Alpha participant'):
                validate(folder,folder)


if __name__ == '__main__':
    unittest.main()
