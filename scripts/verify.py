"""Verify a complete MATLAB output directory against local Python references."""
from pathlib import Path
from argparse import ArgumentParser
import csv
import numpy as np
from generate_reference import DATA as TARGET


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read(path):
    return np.loadtxt(path, delimiter=',', skiprows=1, dtype=int)


def validate(folder, inputs=TARGET):
    base = read(inputs/'kontrol.csv')
    alpha = read(inputs/'alfa3.csv')
    check(np.array_equal(base[:,:2],alpha[:,:2]),'Alpha participant/order mismatch')
    ref = np.column_stack((base, alpha[:,2], read(inputs/'yeni20.csv')))
    check(ref.shape == (560,10), 'Unexpected reference dimensions')
    ids = np.repeat(np.arange(1,21),28)
    y = np.repeat(np.arange(40)%2,14)
    check(np.array_equal(ref[:,[0,1,7,8]], np.c_[ids,y,ids+20,y]), 'Group order differs')
    expected = [(206,74,74,206), (163,117,123,157), (226,54,78,202),
                (223,57,100,180), (220,60,73,207), (200,80,97,183)]
    manual = np.column_stack((read(folder/'tahminler.csv'), read(folder/'yeni20_tahminler.csv')))
    check(np.array_equal(ref,manual), 'Manual MATLAB predictions differ')
    check(np.array_equal(ref,read(folder/'toolbox_tahminler.csv')), 'Toolbox predictions differ')
    with (folder/'sonuclar.csv').open(encoding='utf-8-sig',newline='') as f:
        rows = list(csv.reader(f))[1:]
    check(len(rows)==6, 'Missing model results')
    for j,(tn,fp,fn,tp) in enumerate(expected):
        p = ref[:,[2,3,4,5,6,9][j]]
        check(np.array_equal(np.bincount(2*y+p,minlength=4), expected[j]), 'Confusion matrix')
        metrics = [tp+tn, 100*(tp+tn)/560, 100*tp/(tp+fn), 100*tn/(tn+fp),
                   200*tp/(2*tp+fp+fn), tn,fp,fn,tp,0]
        check(np.allclose(np.array(rows[j][1:10],float),metrics[:-1],rtol=0,atol=1e-9), 'Metric mismatch')
        if rows[j][10].strip().lower() not in ('', 'nan'):
            check(float(rows[j][10]) == 0, 'MATLAB reported a reference mismatch')
    table = np.loadtxt(folder/'toolbox_sureler.csv',skiprows=1,delimiter=',')
    check(np.array_equal(table[:,:3], [[1,2240,1563],[2,1120,803],[4,560,428],
                                        [8,280,219],[28,80,68],[56,40,35]]), 'Duration mismatch')
    check(np.allclose(table[:,3],100*table[:,2]/table[:,1]),'Duration accuracy mismatch')
    images = list(folder.glob('*.png'))
    check(len(images)==8 and all(p.read_bytes().startswith(b'\x89PNG\r\n\x1a\n') for p in images),
          'Expected 8 PNG files')
    print('PASS: 3,360 matching decisions, six metric rows, six durations and eight PNG files.')


if __name__ == '__main__':
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('folder',type=Path,help='Unzipped full MATLAB output folder')
    validate(parser.parse_args().folder)
