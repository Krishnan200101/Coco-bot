import importlib
import sys
import tensorflow as tf
import os
print('PYTHON:', os.path.abspath(__file__))
print('TF_FILE:', getattr(tf, '__file__', 'NOFILE'))
print('TF_PACKAGE:', getattr(tf, '__package__', 'NOPACKAGE'))
print('TF_PATH:', getattr(tf, '__path__', 'NOPATH'))
print('TF_TYPE:', type(tf))
print('HAS_KERAS:', hasattr(tf, 'keras'))
print('HAS___VERSION__:', hasattr(tf, '__version__'))
print('TF_VERSION:', getattr(tf, '__version__', 'MISSING'))
print('SYS_PATH:', sys.path[:10])
print('DIR_TF_FIRST_50:', dir(tf)[:50])
print('TF_PACKAGE_DIRS:', list(getattr(tf, '__path__', [])))
for p in getattr(tf, '__path__', []):
    print('CONTENTS of', p)
    try:
        print(sorted(os.listdir(p))[:50])
    except Exception as exc:
        print('LIST ERROR', exc)
