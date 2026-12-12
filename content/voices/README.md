# Latin voices

The eight Latin voices the app ships (R20.2), tuned by Jason's ear on the Beelink (2026-12-05), and
how they are made (R20.6, design §7.5). No voice file is kept in git: `make voices` (part of
`make packs`, and run by CI) makes them into `app/assets/voices/` from the official downloads.

```
cd content && make voices        # or: python -m missal_content.voice_files
```

Downloads are cached in `content/sources/voices/` (git-ignored; CI caches it too).

## What the script does (`missal_content/voice_files.py`)

1. **Download and check** each file in `voices.yaml` against its pinned SHA-256.
2. **Kokoro** (multi-language v1.0, int8): keeps only George, Dora, Alex, Santa and Nicola in
   `voices.bin` and sets the speaker count to match; the sound is bit-identical to the full model.
   It also seeds the model's two random nodes: unseeded, each launch of the app made a slightly
   different sound (R20.4).
3. **Ona and Riccardo** (Piper, from sherpa-onnx's releases): copied as they are; Riccardo full
   size, because the int8 copy sounded wrong.
4. **Serena** (Piper's own files at a pinned revision): given the settings sherpa-onnx reads and
   made into int8 with onnxruntime's standard quantizer, the same recipe as the Beelink file
   (byte for byte, with the versions in `requirements.txt`).
5. **Check** every made file against the `made` checksums in `voices.yaml`; a different file
   fails the build.
6. **Write** `voices.json` for the app: each voice's engine, speaker, sample rate, speed, pitch,
   shelves, and the pauses.

The Latin word lists the voices read from are made by `missal_content/latin_words.py` (see the
content README).

## Licences

Kokoro: Apache 2.0. Riccardo: M-AILABS data. Ona: CC BY-SA 3.0 (Spain). Serena: trained on
CC BY 4.0 synthetic data. Each download's own licence or model card is kept beside its model.
Credits in the app and the Ona share-alike question are settled before release.
