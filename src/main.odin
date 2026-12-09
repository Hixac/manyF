package main

import "core:os"
import "core:fmt"
import "core:strconv"
import "core:c"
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
    defer srv.stop_tcp_server(&server)
    if err != .NONE {
        fmt.println(err)
        fmt.println(px.errno())
        os.exit(1)
    }

    for {
        client, err_srv := clt.accept_client(&server)
        if err_srv != nil {
            fmt.println(err_srv)
            os.exit(1)
        }

        buf, err_clt := clt.receive(&client)
        defer delete(buf)
        if err_clt != nil {
            fmt.println(err_clt)
            os.exit(1)
        }

        r, err := http.parse_http_request(buf)  // ignores status-line
        fmt.println(r)
        if r.target == "/send_me_404" {
            response, err := http.create_response(404, nil, "")
            if err != nil {
                fmt.println(err)
                os.exit(1)
            }
            response_text := http.response_to_text(response)
            px.send(client.socket, raw_data(response_text), cast(c.size_t)len(response_text), nil)
        }

        clt.close_client(client)
    }
}
