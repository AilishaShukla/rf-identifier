# RF Signal Identifier

A "Shazam for radio waves": give it a short radio recording and it tells you what kind of signal it is (AM, FM, FSK, PSK, or noise), with a confidence score. If it doesn't recognize the signal, it says "unknown" instead of guessing.

The model is trained on simulated signals and tested on real I/Q recordings.

## Status

Early development. Software only for now; SDR hardware support is planned for later.

## Tech stack

Python, NumPy, SciPy, scikit-learn, PyTorch, Matplotlib, Streamlit, pytest

## Pipeline

I/Q source → preprocessing → spectrogram → model → "unknown" check → demo app
