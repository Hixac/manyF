package main

import "core:os"
import "core:fmt"
import px "core:sys/posix"
import "core:strings"

main :: proc() {
    if len := len(os.args); len < 2 || len > 2 {
        fmt.println("USAGE: %v [DOMAIN: string]", os.args[0])
        os.exit(1)
    }

    ip, err := strings.clone_to_cstring(os.args[1])
    if err != .None {
        fmt.println("FATAL: failed to allocate memory for string cloning")
        os.exit(2)
    }

    hints: px.addrinfo
    servinfo: ^px.addrinfo

    hints.ai_family = .UNSPEC
    hints.ai_socktype = .STREAM

    if status := px.getaddrinfo(ip, nil, &hints, &servinfo); status != .NONE {
        fmt.eprintfln("might gai error: %v", px.gai_strerror(status))
        os.exit(3)
    }
    defer px.freeaddrinfo(servinfo)

    ipstr: [px.INET6_ADDRSTRLEN]byte
    for p := servinfo; p != nil; p = p.ai_next {
        addr: rawptr = nil
        ipver: string
        ipv4: ^px.sockaddr_in
        ipv6: ^px.sockaddr_in6

        if p.ai_family == .INET {
            ipv4 = cast(^px.sockaddr_in)p.ai_addr
            addr = &ipv4.sin_addr
            ipver = "IPv4"
        } else {
            ipv6 = cast(^px.sockaddr_in6)p.ai_addr
            addr = &ipv6.sin6_addr
            ipver = "IPv6"
        }

        px.inet_ntop(p.ai_family, addr, raw_data(ipstr[:]), size_of(ipstr))
        fmt.printfln("   %s: %s", ipver, ipstr)
    }
}
