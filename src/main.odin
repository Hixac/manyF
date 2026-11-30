package main

import "core:os"
import "core:fmt"
import "core:strconv"
import srv "server"
import clt "client"
import px "core:sys/posix"
import "http"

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

    server, err := srv.start_tcp_server("127.0.0.1", cast(u16)port)
    if err != .NONE {
        fmt.println(err)
        fmt.println(px.errno())
        os.exit(1)
    }
    defer srv.stop_tcp_server(&server)

    for {
        client, err_srv := clt.accept_client(&server)
        if err_srv != .NONE {
            fmt.println(err)
            os.exit(1)
        }

        buf, err_clt := clt.receive(&client)
        if err_srv != .NONE {
            fmt.println(err)
            os.exit(1)
        }

        http.parse_http(&buf)

        delete(buf)
    }
}
