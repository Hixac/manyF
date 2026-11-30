package http

import "core:fmt"
import "core:strings"

HttpErrors :: enum {
    NONE,
    MALFORMED_HTTP_REQUEST,
}

RawRequest :: struct {
    text: ^string,
    offset: int,
}

Request :: struct {
    text: ^string,

    m: Method
}

Method :: enum {
    GET,
    POST,
    PUT,
    PATCH,
    DELETE,
    HEAD,
    OPTIONS,
    QUERY,
    CONNECT,
    TRACE,
}

parse_http :: proc(raw_text: ^[dynamic]byte) -> (r: Request, err: HttpErrors) {
    text := strings.clone_from_bytes(raw_text[:])
    rr := RawRequest { text = &text, offset = 0 }

    r.text = &text  // the final owner

    method_str := eat_word(&rr)
    method, ok := match_method(method_str)
    if !ok do return r, .MALFORMED_HTTP_REQUEST

    target := parse_request_target(&rr, method) or_return

    return r, .NONE
}

@(private)
parse_request_target :: proc(rr: ^RawRequest, method: Method) -> (target: string, err: HttpErrors) {
    switch method {
    case .GET, .POST, .PUT, .PATCH, .DELETE, .HEAD, .QUERY, .TRACE:

    case .CONNECT:
    case .OPTIONS:
    }

    return target, err
}

@(private)
trim_host :: proc(rr: ^RawRequest) -> string {
    switch rr.text[rr.offset] {
    case '/': return ""
    case '*': return ""
    case:
    }

    last_slash := rr.offset
    for i := rr.offset; i < len(rr.text); i += 1 {
        s := rr.text[i]

        if s == ':' do i += 2
        if s == '/' {
            last_slash = i
            break
        }
    }

    ret := rr.text[rr.offset:last_slash]
    rr.offset = last_slash
    return ret
}

@(private)
match_method :: proc(repr: string) -> (Method, bool) {
    switch repr[0] {
    case 'G':       return .GET,     repr[1:] == "ET"
    case 'P':
        switch repr[1] {
        case 'O':   return .POST,    repr[2:] == "ST"
        case 'U':   return .PUT,     repr[2:] == "T"
        case 'A':   return .PATCH,   repr[2:] == "TCH"
        case:       return .GET,     false
        }
    case 'D':       return .DELETE,  repr[1:] == "ELETE"
    case 'H':       return .HEAD,    repr[1:] == "EAD"
    case 'O':       return .OPTIONS, repr[1:] == "PTIONS"
    case 'Q':       return .QUERY,   repr[1:] == "UERY"
    case 'C':       return .CONNECT, repr[1:] == "ONNECT"
    case 'T':       return .TRACE,   repr[1:] == "RACE"
    case:           return .GET,     false
    }
}

@(private)
eat_word :: proc(rr: ^RawRequest) -> (word: string) {
    for i := rr.offset; i < len(rr.text); i += 1 {
        if rr.text[i] == ' ' {
            word = rr.text[rr.offset:i]
            rr.offset = i
            break
        }
    }

    return word
}

@(private)
eat_key :: proc(rr: ^RawRequest, key: string) -> (value: string) {
    return value
}
