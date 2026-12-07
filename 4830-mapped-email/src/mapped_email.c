// SPDX-License-Identifier: BSD-2-Clause
// SPDX-FileCopyrightText: 2026 Kai 'wusel' Siering <wusel+src@uu.org>
// Must not be used outside an 4830.org-firmware and/or to decipher contact
// details from data provided by 4830.org e. V.
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const char suffix[] = "@contacts.4830.org";
static const char source[] =
    "qmvzjypkhtxanrslfgeuicwobd" "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    "-.@+=_/*0123456789!#$&?^{|}~";
static const char target[] =
    "zabqkiwjnsdmhutflcorygpevx" "NOPQRSTUVWXYZABCDEFGHIJKLM"
    "=_/*-.@+!#$&?^{|}~0123456789";

// ASCII atext, with '/' reserved for escapes. A mapped dot can occur at
// the beginning or end of the alias local part, so escape it as well.
static const char atom[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-=?^_`{|}~";

static char substitute(char c) {
    const char *p = strchr(source, c);
    return p ? target[p - source] : c;
}

static bool is_control(unsigned char c) {
    return c < 0x20 || c == 0x7f;
}

static bool has_control(const char *s) {
    for (; *s; s++)
        if (is_control((unsigned char)*s))
            return true;
    return false;
}

// A classic alias cannot end in '/' before the suffix: its decoded domain
// would be empty. Reserve that final '/' for addresses containing a slash.
static void encode_slash_address(const char *address) {
    for (; *address; address++) {
        char mapped = substitute(*address);
        if (strchr(atom, mapped))
            putchar((unsigned char)mapped);
        else
            printf("/%02X", (unsigned int)(unsigned char)*address);
    }
    putchar('/');
    puts(suffix);
}

static int hex_digit(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    return -1;
}

// Decode into a separate buffer so a non-matching input can still be handled
// by the classic mapping. Accept both a full alias and its bare local part.
static bool decode_slash_alias(const char *body, size_t len, char *out) {
    bool slash = false, at = false;
    size_t i = 0;
    while (i < len) {
        char c = body[i++];
        if (c == '/') {
            if (len - i < 2)
                return false;
            int hi = hex_digit(body[i++]);
            int lo = hex_digit(body[i++]);
            if (hi < 0 || lo < 0)
                return false;
            c = (char)(hi * 16 + lo);
            if (is_control((unsigned char)c))
                return false;
            slash |= c == '/';
            at |= c == '@';
        } else {
            if (!strchr(atom, c))
                return false;
            c = substitute(c);
        }
        *out++ = c;
    }
    *out = '\0';
    return slash && at;
}

int main(int argc, char *argv[]) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <string>\n", argv[0]);
        return EXIT_FAILURE;
    }
    const char *input = argv[1];
    if (!*input)
        return EXIT_SUCCESS;

    const char *first_at = strchr(input, '@');
    const bool alias = first_at && strcmp(first_at, suffix) == 0;
    const size_t len = alias ? (size_t)(first_at - input) : strlen(input);
    // A plaintext mailbox can contain slashes before its final '@'. The
    // old unsuffixed result puts its last slash after the last '@' instead.
    const char *last_slash = strrchr(input, '/');
    if (!alias && first_at && last_slash && last_slash < strrchr(input, '@') && !has_control(input)) {
        encode_slash_address(input);
        return ferror(stdout) ? EXIT_FAILURE : EXIT_SUCCESS;
    }

    char *out = malloc(len + 1);
    if (!out) {
        perror("malloc");
        return EXIT_FAILURE;
    }
    if ((!first_at || alias) && len && input[len - 1] == '/' &&
        decode_slash_alias(input, len - 1, out)) {
        puts(out);
    } else {
        for (size_t i = 0; i < len; i++)
            out[i] = substitute(input[i]);
        out[len] = '\0';
        fputs(out, stdout);
        puts(strchr(out, '@') ? "" : suffix);
    }
    free(out);
    return ferror(stdout) ? EXIT_FAILURE : EXIT_SUCCESS;
}
