# Offline Clipper — Windows setup

Cutroom makes portrait MP4 clips beside the input video. It uses local Whisper small on CPU, Qwen 2.5 7B via localhost, and FFmpeg. No API keys or remote inference. Use Windows 10/11 x64 and 64-bit Python 3.12 with Tcl/Tk and the Python launcher.

## Check your PC

Open PowerShell in the project folder and run

```powershell
py -3.12 --version
ffmpeg -version
ffprobe -version
ffmpeg -hide_banner -filters | Select-String 'subtitles|crop|scale'
ffmpeg -hide_banner -encoders | Select-String 'h264_amf|libx264'
ollama --version
ollama list
```

Install only missing components. The models and Ollama can require several gigabytes. Use an internet connection for setup.

```powershell
winget install -e --id Python.Python.3.12
winget install -e --id Gyan.FFmpeg
winget install -e --id Ollama.Ollama
```

Reopen PowerShell and repeat the checks. Launch Ollama from Start if the server is unreachable. Use a full FFmpeg 7 or newer build with ffprobe, libass and libx264. AMF also needs a compatible AMD driver. An encoder listing alone does not prove hardware encoding works.

## Install the desktop app

Run **Cutroom-Setup.exe** after installing Python. The unsigned per-user installer creates a virtual environment in `%LOCALAPPDATA%\Cutroom`, installs its bundled Windows packages without contacting PyPI, and adds **Cutroom** to Start. Python, FFmpeg, Ollama and both model caches are separate. If imports fail with a DLL error, install the Microsoft Visual C++ 2015–2022 x64 redistributable from Microsoft.

In PowerShell prepare the models once while connected

```powershell
ollama pull qwen2.5:7b
& "$env:LOCALAPPDATA\Cutroom\.venv\Scripts\python.exe" -c "from faster_whisper import WhisperModel; WhisperModel('small', device='cpu', compute_type='int8')"
```

Then open **Cutroom** from Start. Keep Ollama running. To remove the app, close it and delete its Start shortcut and the Cutroom folder under LocalAppData. The shared model caches and separately installed prerequisites remain.

## Alternative setup from source

Extract the source archive first. Run these commands from the extracted folder.

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
ollama pull qwen2.5:7b
.\.venv\Scripts\python.exe -c "from faster_whisper import WhisperModel; WhisperModel('small', device='cpu', compute_type='int8')"
```

The multilingual small model runs in int8 mode to keep memory use down. Keep the same Windows account for offline use so both caches are available.

## Acceptance test

Use speech-test.mp4 for one clip. It contains 23 seconds of synthetic English speech and a moving test pattern. Verify the hook against scratch/speech.txt and check it disappears at three seconds. Check caption timing and listen for audio sync. Repeat with wide, square, tall and rotated footage. Use real speaker footage for face tracking.

For every output, verify the video stream with

```powershell
ffprobe -v error -select_streams v:0 -show_entries stream=width,height,sample_aspect_ratio,display_aspect_ratio,duration:stream_side_data=rotation -of json "clip.mp4"
```

Require 1080 by 1920, square pixels, 9:16 display, no effective rotation and 20–60 seconds. Inspect decoded frames for borders and distorted geometry. Metadata alone cannot establish those properties.

## Using Cutroom

Launch the Ollama desktop service. After the initial downloads you can disconnect from the internet. From the source directory in PowerShell run

```powershell
.\.venv\Scripts\python.exe clipper.py
```

Choose a file, enter a positive count, and click **Create clips**. Leave the app open until it finishes. Use a writable source folder with free space for MP4 exports. The CLI uses the same pipeline.

```powershell
.\.venv\Scripts\python.exe clipper.py "C:\Videos\talk.mp4" 3
.\.venv\Scripts\python.exe test_geometry.py
```

Whisper transcribes the first audio track with word timestamps. Qwen ranks overlapping sentence groups, and only hooks copied verbatim from the transcript are accepted. This keeps hooks in the original language. Check transcription accuracy and context before publishing. A short video or too few verified non-overlapping selections can produce fewer clips than requested. The AI pass can take considerable time for a long recording on CPU.

The app samples frames to detect existing borders, accounts for rotation and pixel aspect ratio, crops to fill, and encodes H.264 at 30 fps with AAC. Software encoding is the default. If you check “Use AMD GPU for export only”, it tries AMF for each selected clip and retries in software on encoder failure. Each file stays temporary until it passes ffprobe and a sampled dark-border check. Variable borders, very dark scenes and unusual aspect ratios can confuse automatic detection. Install fonts for the spoken language if characters appear as boxes.


## Tracking and verification

YuNet runs locally at four samples per second. The crop follows a face with smoothing, using face size, continuity and relative mouth motion to choose among people. It holds the last position through detection gaps and centers when no face is detected. It can choose the wrong speaker in groups, with rapid cuts, or with obscured mouths. The bundled [YuNet model](https://github.com/opencv/opencv_zoo/tree/main/models/face_detection_yunet) is distributed under the included MIT license.

Testing used Linux, a virtual display, real Whisper and Qwen models, FFmpeg 7.1 and libx264. Windows installation, AMF and multi-speaker accuracy have not been validated. The source test fixture uses generated speech. Run `python test_clipper.py` and `python test_geometry.py` in the prepared environment.

## Rebuild on Windows

With NSIS 3 on PATH and 64-bit Python 3.12, run from the extracted source directory

```powershell
py -3.12 -m pip download --only-binary=:all: -d wheels -r requirements.txt colorama
makensis launcher.nsi
makensis setup.nsi
```

## Long videos and hardware use

Leave the GPU box unchecked to use CPU processing. Whisper uses up to four threads, Ollama receives num_gpu=0 and num_thread=2, and libx264 uses four encoding threads. These settings do not cap overall system use. Check the PROCESSOR column of `ollama ps` during selection to confirm the server is using CPU. The app does not change voltages, clocks, power limits or fan settings. It does not monitor temperature or shut down automatically if hardware overheats.

The whole audio track is transcribed in memory. Qwen scores at most 30 candidates for up to three requested clips, or ten candidates per requested clip for larger counts. Sampling evenly across the recording saves time but can miss highlights. Two-hour videos have not been benchmarked on the target PC. Start with a short test and keep the PC ventilated.

## 0.2.1 export fix

This version loads FFmpeg filter graphs with -/filter:v and checks FFmpeg before transcription. For an existing installation, close the app, run Cutroom-Update-0.2.1.exe and reopen from Start. Retry the original video. Earlier builds did not save the transcript or selections after a failed export. The update leaves the local AI models alone.
