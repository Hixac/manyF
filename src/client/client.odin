package client

import px "core:sys/posix"
import "../http"

Client :: struct {
    socket: px.FD,
    addr: px.sockaddr_in
}

close :: proc(client: ^Client) {
    http.close(client.socket)
    client.socket = 0
}

BUFFER_SIZE :: 1024
// return allocated on the heap \[dynamic\]byte that needs to be freed later
receive :: proc(client: ^Client) -> [dynamic]byte {
    // allocator can be changed in the future
    buf := make([dynamic]byte, BUFFER_SIZE)

    looped := 1
    for {
        read := px.recv(
            client.socket,
            raw_data(buf[BUFFER_SIZE * (looped - 1):BUFFER_SIZE * looped]),
            BUFFER_SIZE,
            nil
        )

        if read == 0 do break
        if read < BUFFER_SIZE do break
        if read < 0 do panic("Failed to read data")

        resize(&buf, BUFFER_SIZE * (looped + 1))
        looped += 1
    }

    return buf
}
