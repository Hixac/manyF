package server


Error :: enum {
    NONE,
    AT_MAKE,
    AT_SOCKET_CREATION,
    AT_SETSOCKOPT,
    AT_BIND,
    AT_LISTEN,
    AT_INET_PTON,
    AT_STRING_CLONING,
    AT_ACCEPT,
    AT_RECEIVE,
    AT_SEND
}
