const std = @import("std");
const net = std.net;
const mem = std.mem;

// Define the port to listen on.
// uWSGI often runs on 8000 or 8080 or a unix socket. We'll use TCP 8080.
const PORT = 8080;

pub fn main() !void {
    // 1. Initialize an allocator.
    // In Zig, manual memory management is key. We use a GeneralPurposeAllocator here.
    // This allocator is safe and detects memory leaks in debug builds.
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    
    // Ensure we deinitialize the allocator when the program exits to free memory.
    defer _ = gpa.deinit();
    
    const allocator = gpa.allocator();
    // We might need the allocator for more complex tasks, avoiding unused variable error.
    _ = allocator; 

    // 2. Parse the IP address and port.
    // "127.0.0.1" binds to localhost.
    // try allows us to propagate errors if the IP string is invalid.
    const address = try net.Address.parseIp("127.0.0.1", PORT);

    // 3. Create and listen on a TCP socket.
    // The `reuse_address` option allows us to restart the server immediately
    // without waiting for the OS to release the port (SO_REUSEADDR).
    var server = try address.listen(.{
        .reuse_address = true,
    });
    
    // Ensure the server socket is closed when we exit.
    defer server.deinit();

    // Print a message to the console so we know it's running.
    std.debug.print("Zig uWSGI-like Server running on http://127.0.0.1:{d}\n", .{PORT});

    // 4. Accept loop.
    // This loop runs forever, waiting for new connections.
    std.debug.print("Entering accept loop...\n", .{});
    while (true) {
        std.debug.print("Waiting for connection...\n", .{});
        // Accept a new incoming connection.
        // This call blocks (waits) until a client connects.
        // It returns a Connection object containing the stream.
        const connection = server.accept() catch |err| {
            std.debug.print("Error accepting connection: {}\n", .{err});
            continue;
        };
        
        // 5. Handle the connection in a separate thread.
        // This allows the server to handle multiple clients concurrently (multi-threading).
        // We spawn a new thread running the `handle_client` function.
        // We pass the `connection` object as an argument tuple.
        const thread = std.Thread.spawn(.{}, handle_client, .{connection}) catch |err| {
            std.debug.print("Error spawning thread: {}\n", .{err});
            continue;
        };
        
        // Detach the thread. This tells the OS that we don't intend to `join` (wait for)
        // this thread later. Its resources will be automatically cleaned up when it finishes.
        thread.detach();
    }
}

// Function to handle a single client request.
// It reads the request, processes it, and sends a response.
// This runs in its own thread.
fn handle_client(connection: net.Server.Connection) void {
    // Ensure the connection is closed when this function returns.
    // This is crucial to prevent resource leaks (open file descriptors).
    defer connection.stream.close();

    // Create a buffer to hold the incoming request data.
    // 4096 bytes (4KB) is usually enough for simple headers.
    var buffer: [4096]u8 = undefined;

    // Read data from the client.
    // We use `read` which fills the buffer with available data.
    // We use `catch` to handle potential errors (like connection reset) without crashing the thread.
    const bytes_read = connection.stream.read(&buffer) catch |err| {
        std.debug.print("Error reading request: {}\n", .{err});
        return;
    };

    // If 0 bytes are read, it means the client closed the connection.
    if (bytes_read == 0) return;

    // Slice the buffer to get only the valid data we read.
    const request_data = buffer[0..bytes_read];

    // Simple parsing to get the first line (e.g., "GET / HTTP/1.1")
    // We split the request by line breaks ("\r\n").
    var line_iterator = mem.splitSequence(u8, request_data, "\r\n");
    // Get the first part (the request line) or default to "Unknown" if missing.
    const first_line = line_iterator.next() orelse "Unknown Request";

    // Log the request to the console.
    std.debug.print("Received Request: {s}\n", .{first_line});

    // 6. "Application" Logic.
    // In a real uWSGI server, this would pass the request to a Python/Ruby/etc application.
    // Here, we simulate a simple application response.
    const app_body = application_entry_point(request_data);

    // 7. Send the Response.
    // We construct a standard HTTP response.
    // Status Line: HTTP/1.1 200 OK
    // Headers: Content-Type, Content-Length, Connection
    // Body: The content from our "app".
    
    const response_headers = 
        "HTTP/1.1 200 OK\r\n" ++
        "Content-Type: text/html; charset=utf-8\r\n" ++
        "Connection: close\r\n" ++ // We close the connection after sending (simple mode)
        "\r\n";

    // Write headers to the client
    _ = connection.stream.writeAll(response_headers) catch |err| {
        std.debug.print("Error writing headers: {}\n", .{err});
        return;
    };

    // Write body to the client
    _ = connection.stream.writeAll(app_body) catch |err| {
        std.debug.print("Error writing body: {}\n", .{err});
        return;
    };
}

// This function simulates the "application" part of uWSGI.
// It takes the raw request and returns the response body.
// You can imagine this calling a Python script or other logic.
fn application_entry_point(request: []const u8) []const u8 {
    // We can inspect the request here if we want.
    _ = request; // specific suppression of unused variable
    
    return 
        \\<!DOCTYPE html>
        \\<html>
        \\<head><title>Zig uWSGI-like Server</title></head>
        \\<body style="font-family: sans-serif; text-align: center; padding: 50px;">
        \\  <h1>Hello from Zig!</h1>
        \\  <p>This is a minimalist web server built with Zig.</p>
        \\  <p>It behaves like a simple application container.</p>
        \\  <hr>
        \\  <small>Powered by Zig Standard Library</small>
        \\</body>
        \\</html>
    ;
}
