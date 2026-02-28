# Release Notes

## Version 0.1.0 (Initial Release)

We are excited to announce the first release of **ZWS (Zig Web Server)**, a minimalist, multi-threaded web server designed for educational purposes and as a lightweight application container foundation.

### Key Features
- **Minimalist Core**: Built using only the Zig Standard Library (`std.net`, `std.Thread`) with zero external dependencies.
- **Multi-threaded Architecture**: Efficiently handles multiple concurrent connections using a thread-per-request model.
- **Application Container Design**: Mimics the architecture of servers like uWSGI, separating the server infrastructure from the application logic.
- **Educational Value**: Every critical section of the code is heavily commented to explain Zig concepts and server mechanics.
- **Optimization**: Includes build configuration for small, optimized release binaries (`ReleaseSmall`).

### Deployment Guides
This release includes conceptual tutorials for extending ZWS to support:
- Python frameworks (Flask, Django) via WSGI.
- Frontend SPAs (React, Vue, Next.js).
- JSON APIs.

### Getting Started
To build and run the server:
```bash
zig build run
```
For a release build:
```bash
zig build -Doptimize=ReleaseSmall
```

### Known Limitations
- This is an initial release focused on core architecture.
- HTTP/1.1 support is basic (no keep-alive, chunked transfer encoding, etc.).
- "Application Logic" is currently simulated within `src/main.zig`.
