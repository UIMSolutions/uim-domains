#!/usr/bin/env bash
clear
dub remove uim-foundation
dub remove uim-framework
dub fetch 
dub upgrade -s
dub build --compiler=ldc2 --build=release --arch=x86_64