#!/bin/bash
swiftc $(ls *.swift | grep -v "\.test\.swift$") -o bin.o
sudo cp bin.o /usr/local/bin/automagic