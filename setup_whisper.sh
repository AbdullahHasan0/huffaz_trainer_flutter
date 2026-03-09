#!/bin/bash

# setup_whisper.sh
# Automates the compilation and installation of whisper.cpp for the Huffaz Trainer app.
# Run this in your Online IDE (Project IDX / Linux) terminal.

set -e # Exit on error

echo "-------------------------------------------------------"
echo "🚀 Starting whisper.cpp Setup for Huffaz Trainer..."
echo "-------------------------------------------------------"

# 1. Clone whisper.cpp if not exists
if [ ! -d "whisper.cpp" ]; then
    echo "📦 Cloning whisper.cpp repository..."
    git clone https://github.com/ggerganov/whisper.cpp
else
    echo "✅ whisper.cpp directory found. Skipping clone."
fi

cd whisper.cpp

# 2. Build the shared library using CMake
echo "🔨 Compiling whisper.cpp as a shared library..."
mkdir -p build
cmake -S . -B build -DBUILD_SHARED_LIBS=ON
cmake --build build --config Release

# 3. Create JNI directory structure for Flutter/Android
echo "📂 Setting up Android jniLibs structure..."
# We assume arm64-v8a for most modern emulators/phones in IDX
JNI_PATH="../android/app/src/main/jniLibs/arm64-v8a"
mkdir -p "$JNI_PATH"

# 4. Copy the compiled library
if [ -f "build/libwhisper.so" ]; then
    cp build/libwhisper.so "$JNI_PATH/"
    echo "✅ Success! libwhisper.so copied to $JNI_PATH"
else
    echo "❌ Error: Could not find build/libwhisper.so. Compilation might have failed."
    exit 1
fi

echo "-------------------------------------------------------"
echo "🎉 Setup Complete! You can now run the app with 'flutter run'."
echo "-------------------------------------------------------"
