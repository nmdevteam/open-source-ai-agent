# Installation (Windows)
1. Install Flutter stable and Visual Studio with "Desktop development with C++".
2. Install llama.cpp (`winget install llama.cpp`).
3. Get a chat GGUF model.
4. In the repo root: `powershell -ExecutionPolicy Bypass -File scripts\start_model.ps1`
   (add `-Model C:\path\model.gguf` for another file).
5. In a second terminal:

       cd apps/client
       flutter create --platforms=windows,android --project-name client .
       flutter pub get
       flutter run -d windows

Android builds contain the app shell; chat does not work on Android yet.
