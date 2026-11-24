package main

import "core:os"
import "core:fmt"
import px "core:sys/posix"
import "core:c"
import "core:strconv"

help :: proc() {
    fmt.printfln("%s: [0 >= PORT >= 65536]", os.args[0])
}

parse_args :: proc() -> (port: int, ok: bool) {
    if len(os.args) > 2 || len(os.args) < 2 {
        help()
        return 0, false
    }

    port, ok = strconv.parse_int(os.args[1])
    if !ok {
        help()
        fmt.printfln("FATAL(%v): provided PORT is not a number", os.args[1])
        return
    }

    return
}

main :: proc() {
    port, ok := parse_args()
    if !ok do os.exit(1)

    server_fd := px.socket(.INET, .STREAM)
    if server_fd == -1 {
        fmt.eprintln("FATAL: failed to create a socket")
        os.exit(1)
    }
    defer px.close(server_fd)

    addr := px.in_addr {
        s_addr = u32be(px.INADDR_ANY)
    }

    server := px.sockaddr_in {
        sin_family = .INET,
        sin_port = u16be(port),
        sin_addr = addr
    }

    reuse: c.int = 1
    if px.setsockopt(server_fd, px.SOL_SOCKET, px.Sock_Option.REUSEADDR,
        &reuse, size_of(reuse)) != px.result.OK {
        fmt.eprintln("FATAL at setsockopt(SO_REUSEADDR): ", px.errno())
    }

    err := px.bind(server_fd, cast(^px.sockaddr)&server, size_of(server))
    if err == .FAIL do fmt.eprintln("FATAL at bind(): ", px.errno())

    err = px.listen(server_fd, 128)
    if err == .FAIL do fmt.eprintln("FATAL at listen(): ", px.errno())

    fmt.printfln("Server is listening on %v", port)

    BUFFER_SIZE :: 1024
    buf := [BUFFER_SIZE]byte {}
    client := px.sockaddr_in {}
    for {
        client_len: px.socklen_t = size_of(client)
        client_fd := px.accept(server_fd, cast(^px.sockaddr)&client, &client_len)

        if client_fd < 0 do fmt.eprintln("FATAL: could not establish new connection")

        for {
            read := px.recv(client_fd, raw_data(buf[:]), BUFFER_SIZE, nil)

            if read > 0 {
                fmt.printfln("Received: %s", buf)
                break
            }
            if read < 0 do fmt.eprintln("FATAL: client read failed")

            err := px.send(client_fd, raw_data(buf[:]), auto_cast read, nil)
            if err < 0 do fmt.eprintln("FATAL at send(): ", px.errno())
        }
    }
}
