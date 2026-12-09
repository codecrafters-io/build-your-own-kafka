#include <arpa/inet.h>
#include <errno.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

static const unsigned char versions[] = {0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0};

static int transfer(int fd, unsigned char *buffer, size_t length, int writing) {
    while (length) {
        ssize_t count = writing ? write(fd, buffer, length) : read(fd, buffer, length);
        if (count < 0 && errno == EINTR) continue;
        if (count <= 0) return 0;
        buffer += count; length -= (size_t)count;
    }
    return 1;
}

static void serve(int fd) {
    unsigned char header[4];
    while (transfer(fd, header, sizeof(header), 0)) {
        uint32_t encoded;
        memcpy(&encoded, header, sizeof(encoded));
        size_t length = ntohl(encoded);
        if (length < 8 || length > 16 * 1024 * 1024) break;
        unsigned char *request = (unsigned char *)malloc(length);
        if (!request) break;
        if (!transfer(fd, request, length, 0)) { free(request); break; }
        unsigned version = ((unsigned)request[2] << 8) | request[3];
        const unsigned char unsupported[] = {0,35,1,0,0,0,0,0};
        const unsigned char *body = version <= 4 ? versions : unsupported;
        size_t body_length = version <= 4 ? sizeof(versions) : sizeof(unsupported);
        unsigned char response[128];
        encoded = htonl((uint32_t)(4 + body_length));
        memcpy(response, &encoded, 4); memcpy(response + 4, request + 4, 4); memcpy(response + 8, body, body_length);
        free(request);
        if (!transfer(fd, response, 8 + body_length, 1)) break;
    }
}

int main(void) {
    signal(SIGPIPE, SIG_IGN);
    int server = socket(AF_INET, SOCK_STREAM, 0), reuse = 1;
    if (server < 0) return 1;
    setsockopt(server, SOL_SOCKET, SO_REUSEADDR, &reuse, sizeof(reuse));
    struct sockaddr_in address;
    memset(&address, 0, sizeof(address));
    address.sin_family = AF_INET; address.sin_port = htons(9092); address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(server, (struct sockaddr *)&address, sizeof(address)) || listen(server, 16)) { perror("listen"); close(server); return 1; }
    for (;;) {
        int client = accept(server, NULL, NULL);
        if (client < 0) { if (errno == EINTR) continue; break; }
        serve(client); close(client);
    }
    close(server);
    return 1;
}
