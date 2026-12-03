# RF Signal Identifier

## Summary

A "Shazam for radio waves": a program that takes a short radio recording and reports what kind of signal it is, with a confidence score, or says "unknown" when it does not recognize it.

The model is trained on simulated signals and then tested on real recordings. The focus is on closing the gap between the two (the *sim-to-real gap*) and on rejecting unfamiliar signals instead of guessing.

The first phase is software only. SDR hardware will be added when budget allows.

Similar tools already exist (audio fingerprinting against SigIDWiki sounds, the SignalID app, RTL-ML), so this project does not claim to be the first. It aims to stand out through measured robustness and honest "unknown" handling.

**Pipeline:** I/Q source → preprocessing → spectrogram → model → "unknown" check → demo app

## Goals

### Core goals
- Simulate labeled AM, FM, FSK, PSK and noise-only examples
- Build a simple baseline classifier using scikit-learn
- Train a neural network and compare it with the baseline on the same test set
- Measure accuracy across different noise levels (SNR)
- Detect and reject signal types the model was not trained on
- Test on real I/Q recordings, then measure the improvement after reducing the sim-to-real gap
- Build a demo app that shows the top predictions for an uploaded recording

### Stretch goals
- Add SSB, QAM and Morse (CW)
- Read live data from an SDR
- Shrink the model to run on low-cost hardware
- Design a custom RF PCB

### Out of scope
- Decoding message contents or identifying senders
- Transmitting
- Wi-Fi and Bluetooth capture

## Proposed tech stack

| Layer | Tool |
|---|---|
| Language | Python |
| Signal simulation | NumPy, later TorchSig |
| Signal processing | SciPy |
| Baseline model | scikit-learn |
| Neural network | PyTorch |
| Plots | Matplotlib |
| Data format | NumPy files or SigMF |
| Demo app | Streamlit |
| Testing | pytest |
| Version control | Git and GitHub |
| Training GPU (if needed) | Google Colab or Kaggle |
| SDR input (later) | pyrtlsdr or SoapySDR |

## Project layout

```
rf-identifier/
├── data/              # recordings (keep large files out of Git)
├── src/
│   ├── sources.py     # file reader now, SDR reader later
│   ├── simulate.py    # signal generation
│   ├── preprocess.py  # filtering and spectrograms
│   ├── model.py       # network and training
│   └── predict.py     # confidence and "unknown" check
├── app.py             # demo app
├── tests/
└── README.md
```

## Milestones

1. Generate AM and FM signals and plot their spectrograms
2. Add noise, then FSK and PSK
3. Build the baseline classifier
4. Train the neural network
5. Add "unknown" detection
6. Test on real recordings and improve
7. Build the demo and write up results

## Risks

- Real raw I/Q recordings with trustworthy labels may be hard to find. Check this early, since audio-only samples are not the same as I/Q.
- Spectrograms lose phase detail, so some types (such as 16-QAM and 64-QAM) may also need raw I/Q input.
- Check the license of any dataset or recording before using or sharing it.
