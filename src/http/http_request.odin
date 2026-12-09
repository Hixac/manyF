package http

import "core:unicode"
import "core:strings"
import "core:strconv"

RawRequest :: struct {
    text: ^string,
    offset: int,
}

Request :: struct {
    text: string,

    method: Method,
    target: string,
    body: string,
    fields: map[string]string,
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

parse_http_request :: proc(raw_text: [dynamic]byte) -> (r: Request, err: HttpErrors) {
    r.text = strings.clone_from_bytes(raw_text[:])
    rr := RawRequest { text = &r.text, offset = 0 }

    method_str := eat_word(&rr) or_return
    method, ok := match_method(method_str)
    if !ok do return r, .MALFORMED_HTTP_REQUEST

    eat(&rr, " ") or_return

    target := request_target(&rr, method) or_return

    eat(&rr, " ") or_return

    major, minor := http_version(&rr) or_return
    eat_crlf(&rr) or_return

    fields := field_line(&rr) or_return
    eat_crlf(&rr) or_return

    body := message_body(&rr)

    r.method = method
    r.target = target
    r.body = body
    r.fields = fields

    return r, .NONE
}

@(private)
message_body :: proc(rr: ^RawRequest) -> string {
    return rr.text[rr.offset:len(rr.text)]
}

@(private)
match_symbol :: proc(rr: ^RawRequest, sym: u8) -> bool {
    return rr.text[rr.offset] == sym
}

@(private)
field_line :: proc(rr: ^RawRequest) -> (fields: map[string]string, err: HttpErrors) {
    fields = make(map[string]string)

    for !match_crlf(rr) {
        name := field_name(rr) or_return
        eat(rr, ":") or_return
        if match_symbol(rr, ' ') do eat(rr, " ") or_return
        value := field_value(rr) or_return  // it will prob eat up the ows sym so there's need to trim value
        eat_crlf(rr) or_return

        fields[name] = value
    }

    return fields, .NONE
}

@(private)
field_name :: proc(rr: ^RawRequest) -> (string, HttpErrors) {
    return eat_word(rr, ':')
}

@(private)
field_value :: proc(rr: ^RawRequest) -> (string, HttpErrors) {
    return eat_until_crlf(rr)
}

@(private)
http_version :: proc(rr: ^RawRequest) -> (major, minor: int, err: HttpErrors) {
    http_name := eat_word(rr, '/') or_return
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
request_target :: proc(rr: ^RawRequest, method: Method) -> (target: string, err: HttpErrors) {
    switch method {
    case .GET, .POST, .PUT, .PATCH, .DELETE, .HEAD, .QUERY, .TRACE:
        _, query := origin_form(rr) or_return
        target = query
    case .CONNECT:
        target = eat_word(rr) or_return
    case .OPTIONS:
        target = eat_word(rr) or_return
    }

    return target, err
}

@(private)
origin_form :: proc(rr: ^RawRequest) -> (host: string, query: string, err: HttpErrors) {
    host = trim_host(rr)
    query = eat_word(rr) or_return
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
eat_word :: proc(rr: ^RawRequest, until: u8 = ' ') -> (word: string, err: HttpErrors) {
    old := rr.offset
    for !is_at_end(rr) {
        rr.offset += 1
        if rr.text[rr.offset] == until {
            word = rr.text[old:rr.offset]
            return word, .NONE
        }
    }

    return word, .MALFORMED_HTTP_REQUEST
}

@(private)
eat_until_crlf :: proc(rr: ^RawRequest) -> (word: string, err: HttpErrors) {
    old := rr.offset
    for {
        rr.offset += 1
        if match_crlf(rr) {
            return rr.text[old:rr.offset], .NONE
        }

        if is_at_end(rr) do break
    }

    if len(word) == 0 do return word, .MALFORMED_HTTP_REQUEST
    return word, .NONE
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
eat_crlf :: proc(rr: ^RawRequest) -> HttpErrors {
    if rr.text[rr.offset] == '\r' && rr.text[rr.offset + 1] == '\n' {
        rr.offset += 2
        return .NONE
    }
    return .MALFORMED_HTTP_REQUEST
}

@(private)
match_crlf :: proc(rr: ^RawRequest) -> bool {
    if rr.text[rr.offset] == '\r' && rr.text[rr.offset + 1] == '\n' do return true
    return false
}

@(private)
eat_key :: proc(rr: ^RawRequest, key: string) -> (value: string) {
    return value
}

@(private)
is_at_end :: proc(rr: ^RawRequest) -> bool {
    return len(rr.text) < rr.offset
}
