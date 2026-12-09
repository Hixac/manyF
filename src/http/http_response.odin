package http

import "core:strings"

HttpVersion :: enum {
    ZERO_NINE,
    ONE,
    ONE_ONE,
    TWO,
    THREE,
}

Response :: struct {
    version: HttpVersion,

    status_code: u16,
    fields: map[string]string,
    body: string
}

create_response :: proc(status_code: u16, fields: map[string]string, body: string) -> (r: Response, err: HttpErrors) {
    if status_code < 100 || status_code > 599 {
        return r, .MALFORMED_HTTP_RESPONSE
    }

    r.version = .ONE_ONE
    r.status_code = status_code
    r.fields = fields
    r.body = body

    return r, .NONE
}

response_to_text :: proc(r: Response) -> string {
    sb := strings.builder_make()
    defer strings.builder_destroy(&sb)

    ///// STATUS_LINE
    strings.write_string(&sb, "HTTP/")
    switch (r.version) {
    case .ZERO_NINE: strings.write_string(&sb, "0.9 ")
    case .ONE: strings.write_string(&sb, "1.0 ")
    case .ONE_ONE: strings.write_string(&sb, "1.1 ")
    case .TWO: strings.write_string(&sb, "2 ")
    case .THREE: strings.write_string(&sb, "3 ")
    }
    strings.write_int(&sb, auto_cast r.status_code)
    strings.write_string(&sb,  " \r\n")  // space after status code and space as empty reason phrase

    ///// FIELD_LINE
    for key, value in r.fields {
        // I suppose there's better way of doing that
        // but here's naive way
        strings.write_string(&sb, key)
        strings.write_string(&sb, ": ")
        strings.write_string(&sb, value)
        strings.write_string(&sb, "\r\n")
    }

    strings.write_string(&sb, "\r\n")

    ///// MESSAGE BODY
    if len(r.body) != 0 {
        strings.write_string(&sb, r.body)
    }

    return strings.clone(
        strings.to_string(sb)
    )
}
