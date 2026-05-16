A frustration of mine with Swift is having to go through the full project/package setup every time I just want to explore an idea.

Xcode feels heavy for that kind of quick iteration, so I usually start with a single file in a lightweight environment like CodeRunner or Neovim. The missing piece has always been a simple testing setup.

I ended up building a small approach around a dynamic library (MiniTests) that provides basic assertions and a testfunction, and linking it directly into .test.swift scripts from the command line or lightweight editors.

The workflow is simple: compile the library into a dylib, expose minimal testing primitives, and load it at runtime when executing scripts.

It removes duplication, keeps test files clean, and makes Swift scripting feel closer to a fast feedback loop without needing a full Xcode project every time.
