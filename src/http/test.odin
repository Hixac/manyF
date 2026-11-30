package http

import "core:log"
import "core:strings"
import "core:testing"

@(test)
test_trim_host :: proc(t: ^testing.T) {
    hosts := [?]string {
        "https://api.example.com/v1/users?id=123&lang=en",
        "https://app.example.com/search?q=test&page=2",
        "https://www.example.com/products?category=books&sort=price",
        "https://admin.example.com/login?redirect=%2Fdashboard",
        "https://cdn.example.com/assets/app.js?v=2026.11.30",
    }
    expected := [?]string {
        "https://api.example.com",
        "https://app.example.com",
        "https://www.example.com",
        "https://admin.example.com",
        "https://cdn.example.com",
    }

    trimmed := make([dynamic]string)
    defer delete(trimmed)

    for i in 0..<len(hosts) {
        template := [?]string{"GET ", hosts[i], " "}
        text := strings.concatenate(template[:])
        rr := RawRequest {
            text = &text,
            offset = 4
        }

        host := trim_host(&rr)
        append(&trimmed, host)
    }

    for i in 0..<len(expected) {
        testing.expect_value(t, trimmed[i], expected[i])
    }
}
