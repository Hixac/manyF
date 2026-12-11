package main

import "core:os"
import "core:fmt"
import "core:strconv"
import srv "server"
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

    server := srv.init_tcp_server("127.0.0.1", cast(u16)port)

    srv.add_route(&server, "/send_me_404",
        proc(r: http.Request) -> http.Response {
            response := http.create_response(404, nil, "")
            return response
        })

    srv.start_server(server)
}
