package client

import px "core:sys/posix"
import "../http"
import srv "../server"

Client :: struct {
    socket: px.FD,
    addr: px.sockaddr_in
}

accept_client :: proc(server: ^srv.Server) -> (Client, srv.Error) {
    client := Client {}

    client_in := px.sockaddr_in {}

    client_len: px.socklen_t = size_of(client_in)
    client_fd := px.accept(server.socket, cast(^px.sockaddr)&client_in, &client_len)

    if client_fd < 0 do return {}, .AT_ACCEPT

    client.socket = client_fd
    client.addr = client_in

    return client, .NONE
}

close_client :: proc(client: ^Client) {
    http.close(client.socket)
    client.socket = 0
}

BUFFER_SIZE :: 1024
// return allocated on the heap \[dynamic\]byte that needs to be freed later
receive :: proc(client: ^Client) -> ([dynamic]byte, srv.Error) {
    buf, err := make([dynamic]byte, BUFFER_SIZE)
    if err != .None do return {}, .AT_MAKE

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
        if read < 0 do return {}, .AT_RECEIVE

        resize(&buf, BUFFER_SIZE * (looped + 1))
        looped += 1
    }

    return buf, .NONE
}
