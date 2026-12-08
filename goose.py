import os
import time
import warnings
import numpy as np
from tqdm import tqdm
from xgboost.callback import TrainingCallback
from sklearn.preprocessing import RobustScaler
from sklearn.neighbors import NearestNeighbors

warnings.filterwarnings("ignore")
    
def trusted_set(X, y_multi, beta=0.1, benign_labels=0, random_state=42):

    if not (0 < beta <= 1):
        raise ValueError("beta must be in (0, 1]; trusted set cannot exceed 100% of benign dataset")
  
    rng = np.random.default_rng(random_state)
    y_arr = np.asarray(y_multi)
    is_benign = np.isin(y_arr, benign_labels)
    benign_idx = np.where(is_benign)[0]
    if len(benign_idx) == 0:
        raise ValueError("No benign samples found in y_multi.")

    n_sample = max(1, int(beta * len(benign_idx)))
    subset_idx = rng.choice(benign_idx, size=n_sample, replace=False)
    if hasattr(X, "iloc"):
        X_subset = X.iloc[subset_idx]
    else:
        X_subset = X[subset_idx]

    y_subset = np.zeros(len(subset_idx), dtype=int)
    return X_subset, y_subset, subset_idx


def poisoned_set(X, y_multi, subset_idx, poison_classes, benign_labels="benign"):
    
    y_arr = np.asarray(y_multi)
    keep_mask = np.ones(len(y_arr), dtype=bool)
    keep_mask[subset_idx] = False

    if hasattr(X, "iloc"):
        X_new = X.iloc[keep_mask]
    else:
        X_new = X[keep_mask]

    y_new = y_arr[keep_mask]
    is_poisoned = np.isin(y_new, poison_classes)
    y_poisoned = np.where(y_new == benign_labels, 0, 1).astype(int)
    y_poisoned[is_poisoned] = 0
    return X_new, y_poisoned, is_poisoned