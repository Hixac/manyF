package server

import px "core:sys/posix"
import "core:c"
import "core:strings"
import "../http"
import clt "../client"

Server :: struct {
    socket: px.FD,
    endpoint: Endpoint,

    routes: map[string]proc(http.Request) -> http.Response
}

Endpoint :: struct {
    address: string,
    port: u16
}

init_tcp_server :: proc(address: string, port: u16) -> Server {
    server_fd := px.socket(.INET, .STREAM)
    if server_fd == -1 do panic("Can't initialize socket")

    reuse: c.int = 1
    res_opt := px.setsockopt(
        server_fd,
        px.SOL_SOCKET,
        px.Sock_Option.REUSEADDR,
        &reuse,
        size_of(reuse)
    )
    if res_opt != nil do panic("Failed to set setsockopt")

    caddress := strings.clone_to_cstring(address)

    server := px.sockaddr_in {
        sin_family = .INET,
        sin_port = u16be(port),
    }

    res_inet := px.inet_pton(.INET, caddress, &server.sin_addr)
    if res_inet != .SUCCESS do panic("Failed to convert inet_pton")

    err_px := px.bind(server_fd, cast(^px.sockaddr)&server, size_of(server))
    if err_px != nil do panic("Failed to bind")

    err_px = px.listen(server_fd, 128)
    if err_px != nil do panic("Failed to listen to a socket")

    return Server{ socket = server_fd, endpoint = { address, port } }
}

start_server :: proc(server: Server) {
    for {
        client := accept_client(server)

        buf := clt.receive(&client)
        defer delete(buf)

        r, err := http.parse_http_request(buf)

        switch (err) {
        case .NONE:
        case .MALFORMED_HTTP_REQUEST:
            // create_404(...)
            // px.send(client.socket, raw_data(response_text), cast(c.size_t)len(response_text), nil)
            clt.close(&client)
            continue
        }

        call, ok := server.routes[r.target]
        if !ok do continue

        response := call(r)
        response_text := http.response_to_text(response)
        px.send(client.socket, raw_data(response_text), cast(c.size_t)len(response_text), nil)

        // yet we need to close the connection
        // but I consider to set it to timeout after as it widely accepted variant of doing things
        clt.close(&client)
    }
}

stop_tcp_server :: proc(server: ^Server) {
    http.close(server.socket)
    server.socket = 0
}

accept_client :: proc(server: Server) -> clt.Client {
    client := clt.Client {}

    client_in := px.sockaddr_in {}

    client_len: px.socklen_t = size_of(client_in)
    client_fd := px.accept(server.socket, cast(^px.sockaddr)&client_in, &client_len)

    if client_fd < 0 do panic("Failed to accept")

    client.socket = client_fd
    client.addr = client_in

    return client
}

add_route :: proc(server: ^Server, route: string, call: proc(http.Request) -> http.Response) -> (ok: bool) {
    is_there := route in server.routes
    if is_there do return false

    server.routes[route] = call
    return true
}
