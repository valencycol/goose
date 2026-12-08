# Categorical Features Don’t Lie: Detecting Poisoning in Gradient-Boosted Tree Ensembles

**Valency Oscar Colaco**, **Buse Atli**, and **Simin Nadjm-Tehrani**

Institutionen för Datavetenskap (IDA) @ Linköping University, Sweden

---

## About

This repository contains the implementation and experimental artifacts for the paper:

> **Categorical Features Don’t Lie: Detecting Poisoning in Gradient-Boosted Tree Ensembles**

Published at the 38th IEEE International Conference on Tools with Artificial Intelligence (ICTAI 2026).

The source code, configuration details, experimental scripts, and additional materials live in this repository. All code is provided as Jupyter notebooks, allowing you to run the experiments and interact with the execution directly. Files larger than 10 MB (trained models and large datasets) are hosted in a companion repository on Linköping University’s GitLab, tracked with Git LFS:

| Repository | Contents |
| --- | --- |
| [github.com/valencycol/goose](https://github.com/valencycol/goose) | Source code, notebooks, configuration, and experimental scripts (files ≤ 10 MB) |
| [gitlab.liu.se/valco79/goose-models](https://gitlab.liu.se/valco79/goose-models) | Trained models and other artifacts larger than 10 MB, stored with Git LFS |

To get everything:

```bash
# Code (this repository)
git clone https://github.com/valencycol/goose.git

# Large artifacts — requires Git LFS (https://git-lfs.com)
git lfs install
git clone https://gitlab.liu.se/valco79/goose-models.git
```



### Additional metrics

If we consider the detection metrics computed in, for example, `cic-iiot-datasense.ipynb`, the snippet below is taken from that notebook (the *AUROC threshold selection for COMBINED margins* cell) and shows the pattern used throughout all experiments:

```python
# snippet from cic-iiot-datasense.ipynb
from sklearn.metrics import roc_curve, auc
import numpy as np
import matplotlib.pyplot as plt

# ── AUROC threshold selection for COMBINED margins ──────────────────────────
# 1 = poisoned, 0 = clean
y_true = is_poisoned_y0.astype(int)

# Use combined margins
margins_for_auc = np.asarray(combined_margins_y0)

# Lower margin = more suspicious/poisoned
scores = -margins_for_auc

# ROC curve
fpr, tpr, thresholds = roc_curve(y_true, scores)
auroc = auc(fpr, tpr)

# Select threshold using Youden's J statistic
j_scores = tpr - fpr
best_idx = np.argmax(j_scores)

best_score_threshold = thresholds[best_idx]

# Convert threshold back to original combined-margin scale
combined_threshold = -best_score_threshold

print(f"Combined AUROC: {auroc:.4f}")
print(f"Selected combined-margin threshold: {combined_threshold:.6f}")
print(f"TPR: {tpr[best_idx]:.4f}")
print(f"FPR: {fpr[best_idx]:.4f}")

# Poison prediction rule:
# combined margin <= threshold means predicted poisoned
predicted_poison = margins_for_auc <= combined_threshold
```
