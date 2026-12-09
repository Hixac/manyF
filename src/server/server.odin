package server

import px "core:sys/posix"
import "core:c"
import "core:strings"
import "../http"

Server :: struct {
    socket: px.FD,
    endpoint: Endpoint,
}

Endpoint :: struct {
    address: string,
    port: u16
}

start_tcp_server :: proc(address: string, port: u16) -> (Server, Error) {
    server_fd := px.socket(.INET, .STREAM)
    if server_fd == -1 do return Server{}, .AT_SOCKET_CREATION

    reuse: c.int = 1
    res_opt := px.setsockopt(
        server_fd,
        px.SOL_SOCKET,
        px.Sock_Option.REUSEADDR,
        &reuse,
        size_of(reuse)
    )
    if res_opt != .OK {
        return Server{}, .AT_SETSOCKOPT
    }

    caddress, err := strings.clone_to_cstring(address)
    if err != .None do return Server{}, .AT_STRING_CLONING

    server := px.sockaddr_in {
        sin_family = .INET,
        sin_port = u16be(port),
    }

    res_inet := px.inet_pton(.INET, caddress, &server.sin_addr)
    if res_inet != .SUCCESS do return Server{}, .AT_INET_PTON

    err_px := px.bind(server_fd, cast(^px.sockaddr)&server, size_of(server))
    if err_px == .FAIL do return Server{}, .AT_BIND

    err_px = px.listen(server_fd, 128)
    if err_px == .FAIL do return Server{}, .AT_LISTEN

    return Server{ socket = server_fd, endpoint = { address, port } }, .NONE
}

stop_tcp_server :: proc(server: ^Server) {
    http.close(server.socket)
    server.socket = 0
}
