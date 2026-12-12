---
name: ml-model-builder
description: Use when the user wants to design, build, train or export a model for a specific use case: rules or state machines, classical machine learning, or a neural network, picking the lightest that works.
---

# ML model builder

Turn a use case into a working model, with runnable code, an honest evaluation and an exported model. Always pick the lightest kind of model that meets the goal, and say why.

## 1. Pin down the use case
Before writing code, settle these. Ask only for what you can't work out from what the user said or from the data:
- **Task:** classification, regression, detection, segmentation, generation, forecasting, clustering, anomaly detection, ranking or sequence or state tracking.
- **Data:** modality (tabular, text, image, audio, time series, sensor, event logs), how many samples, how it's labelled, how balanced the classes are, and how many features.
- **Can the behaviour be written down?** If an expert can state the rules or states fully, it may need no learning at all.
- **Target hardware:** where it trains, and where it runs (server, desktop, phone, microcontroller).
- **Constraints:** latency, model size, memory, explainability, and accuracy goal.
- **Success metric:** accuracy, F1, mAP, RMSE/MAE, AUC, or something specific to the domain.

With no data, offer a public dataset or a small synthetic one so the pipeline can be proved end to end first.

## 2. Choose the lightest tier that works
Work down this ladder, and stop at the first tier that can meet the goal. Tell the user which tier you picked and why the lighter ones aren't enough.

### Tier 0: no learning (rules, finite state machines, heuristics)
Use this when the behaviour is fully known and fixed. Examples: a protocol parser, a UI or game flow, a vending-machine or order lifecycle, input validation, or a debounce or gesture state.
- Build it as an explicit finite state machine (states, events, transitions) or a rule table.
- It's exact, needs zero data and is fully explainable.
- Note: a finite state machine isn't machine learning. Its probabilistic cousin, the hidden Markov model, is, and it belongs in Tier 1 when the states have to be inferred from noisy data.

### Tier 1: classical machine learning (recommend by default for these cases)
Recommend this over a neural network when any of these hold:
- **Tabular or structured data:** rows and columns, even with millions of rows. Gradient-boosted trees usually match or beat neural networks here.
- **Small data:** under roughly 10k labelled samples, with no pretrained model that fits.
- **Few features you can engineer:** for example sensor statistics, text keywords or counts.
- **Explainability matters:** finance, health, or anything a person has to justify.
- **Tight compute:** microcontrollers, battery devices, or millisecond latency on a CPU.
- **Fast iteration:** training in seconds lets you try many ideas.

Models to reach for:
- **Tabular classification or regression:** LightGBM, XGBoost or CatBoost first. Logistic or linear regression as the baseline. Random forest when you need robustness with little tuning.
- **Small data or high-dimensional data:** SVM, or k-nearest neighbours.
- **Text with little data:** TF-IDF features plus logistic regression or a linear SVM.
- **Clustering:** k-means, DBSCAN or Gaussian mixtures.
- **Anomaly detection:** isolation forest, or one-class SVM.
- **Sequences with hidden states:** hidden Markov models or conditional random fields.
- **Time series:** seasonal-naive and ARIMA or ETS baselines, then gradient boosting on lag features.

Use scikit-learn plus the boosting libraries. Export with ONNX (skl2onnx or onnxmltools), Treelite, or m2cgen to plain C for microcontrollers.

### Tier 2: neural network
Use this only when lighter tiers can't meet the goal, typically when:
- **Raw perceptual data:** images, audio, video, or free-form text where meaning matters.
- **Lots of data:** or a pretrained model to fine-tune.
- **Complex patterns:** that resist hand-made features.
- **Generation:** making text, images or audio.

Architectures to reach for:
- **Images:** fine-tune a pretrained CNN or ViT (MobileNetV3 or EfficientNet for edge devices).
- **Text:** fine-tune a small pretrained transformer (DistilBERT, MiniLM).
- **Audio:** log-mel spectrograms with a small CNN, or a pretrained audio encoder.
- **Time series:** a 1D CNN, GRU/LSTM or a small temporal transformer.
- **Tabular:** an MLP only if it beats the Tier 1 baseline.

### Always compare against a baseline
Even when you go to Tier 2, train a Tier 1 baseline (or a trivial one) and report both. If the neural network doesn't clearly win, recommend the lighter model.

## 3. Build it
Use Python. Use scikit-learn and the boosting libraries for Tier 1, and PyTorch for Tier 2, unless the user asks for something else. Lay the project out as:
```
project/
  data.py      # loading, splits, features or transforms
  model.py     # rules/FSM, classical model or network
  train.py     # training, tuning, checkpoints
  evaluate.py  # metrics on the held-out test set
  export.py    # ONNX / TFLite / C code export
  config.yaml  # hyperparameters
  requirements.txt
```
Follow these rules:
- Set seeds and log the config, so a run can be repeated.
- Make fixed train, validation and test splits, with no leakage. Split time series by time.
- For Tier 1, tune with cross-validation on the training set only.
- For Tier 2, overfit a single small batch first, then train with AdamW, a learning-rate schedule and early stopping.
- Handle class imbalance with weighting or sampling, and report per-class metrics.
- For Tier 0, write unit tests that cover every state and transition.

## 4. Evaluate
- Report the test metric once, at the end, next to the baseline.
- Show a confusion matrix or an error breakdown, plus a few failure examples.
- For Tier 1, show feature importance or SHAP values.
- State plainly what the model can't do, and what data would improve it most.

## 5. Export and deploy
Match the format to the target:
- **Server or desktop:** ONNX with ONNX Runtime, or the native model file.
- **Android:** ONNX Runtime Mobile or TFLite, with int8 or fp16 quantization for neural networks. Check accuracy after quantizing.
- **Microcontroller:** a Tier 0 state machine in C, a Tier 1 model converted to C (m2cgen or emlearn), or TFLite Micro with full int8 quantization.

Include a minimal inference snippet for the target, and report model size and measured latency.

## 6. Hand back
Give the user:
- which tier was used and why the lighter tiers weren't enough
- the code and how to run it
- final metrics against the baseline
- the exported model file and its size
- one or two concrete next steps
