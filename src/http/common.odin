package http

import "core:os"
import "core:fmt"
import px "core:sys/posix"

HttpErrors :: enum {
    NONE,
    MALFORMED_HTTP_REQUEST,
    MALFORMED_HTTP_RESPONSE,
}

close :: proc(socket: px.FD, loc := #caller_location) {
    err := px.close(socket)
    if err != nil {
        fmt.printfln("FATAL in %v at %v:%v:%v with error: %v", loc.file_path, loc.procedure, loc.line, loc.column, px.errno())
        os.exit(1)
    }
}
