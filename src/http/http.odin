package http

import "core:slice"
import "core:unicode"
import "core:fmt"
import "core:strings"
import "core:strconv"

HttpErrors :: enum {
    NONE,
    MALFORMED_HTTP_REQUEST,
}

RawRequest :: struct {
    text: ^string,
    offset: int,
}

Request :: struct {
    text: string,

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
    r.text = strings.clone_from_bytes(raw_text[:])
    rr := RawRequest { text = &r.text, offset = 0 }

    method_str := eat_word(&rr)
    method, ok := match_method(method_str)
    if !ok do return r, .MALFORMED_HTTP_REQUEST

    eat(&rr, " ") or_return

    target := parse_request_target(&rr, method) or_return

    eat(&rr, " ") or_return

    major, minor := http_version(&rr) or_return
    fmt.println(major, minor)

    return r, .NONE
}

http_version :: proc(rr: ^RawRequest) -> (major, minor: int, err: HttpErrors) {
    http_name := eat_word(rr, '/')
    if !strings.equal_fold(http_name, "http") {
        return major, minor, .MALFORMED_HTTP_REQUEST
    }

    eat(rr, "/") or_return
    major = eat_digits(rr) or_return
    eat(rr, ".") or_return
    minor = eat_digits(rr) or_return

    return major, minor, .NONE
}

@(private)
parse_request_target :: proc(rr: ^RawRequest, method: Method) -> (target: string, err: HttpErrors) {
    switch method {
    case .GET, .POST, .PUT, .PATCH, .DELETE, .HEAD, .QUERY, .TRACE:
        _, query := origin_form(rr)
        target = query
    case .CONNECT:
        target = eat_word(rr)
    case .OPTIONS:
        target = eat_word(rr)
    }

    return target, err
}

@(private)
origin_form :: proc(rr: ^RawRequest) -> (host: string, query: string) {
    host = trim_host(rr)
    query = eat_word(rr)
    return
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
eat_word :: proc(rr: ^RawRequest, until: u8 = ' ') -> (word: string) {
    for i := rr.offset; i < len(rr.text); i += 1 {
        if rr.text[i] == until {
            word = rr.text[rr.offset:i]
            rr.offset = i
            break
        }
    }

    return word
}

@(private)
eat_digits :: proc(rr: ^RawRequest) -> (int, HttpErrors) {
    start := rr.offset
    end := rr.offset
    for ; end < len(rr.text); end += 1 {
        if !unicode.is_digit(cast(rune)rr.text[end]) {
            break
        }
    }

    if start == end do return 0, .MALFORMED_HTTP_REQUEST

    number, ok := strconv.parse_int(rr.text[start:end])
    if !ok do return 0, .MALFORMED_HTTP_REQUEST

    rr.offset = end
    return number, .NONE
}

@(private)
eat :: proc(rr: ^RawRequest, word: string) -> HttpErrors {
    if rr.text[rr.offset:rr.offset + len(word)] != word do return .MALFORMED_HTTP_REQUEST
    rr.offset += len(word)
    return .NONE
}

@(private)
eat_key :: proc(rr: ^RawRequest, key: string) -> (value: string) {
    return value
}
