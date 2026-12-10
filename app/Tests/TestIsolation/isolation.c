#define _XOPEN_SOURCE 700
#include "TestIsolation.h"
#include <ftw.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static char root[PATH_MAX];

const char *tannin_test_root(void) { return root; }

static int remove_entry(const char *path, const struct stat *info, int flag, struct FTW *ftw) {
    (void)info; (void)flag; (void)ftw;
    return remove(path);
}

static void remove_root(void) {
    if (root[0] != '\0') nftw(root, remove_entry, 64, FTW_DEPTH | FTW_PHYS);
}

__attribute__((constructor)) static void isolate(void) {
    const char *tmp = getenv("TMPDIR");
    if (tmp == NULL || tmp[0] == '\0') tmp = "/tmp";
    size_t length = strlen(tmp);
    while (length > 1 && tmp[length - 1] == '/') length--;
    snprintf(root, sizeof root, "%.*s/tannin-test-XXXXXX", (int)length, tmp);
    if (mkdtemp(root) == NULL) {
        perror("tannin test isolation");
        abort();
    }
    char path[PATH_MAX];
    snprintf(path, sizeof path, "%s/home", root);
    mkdir(path, 0700);
    setenv("TANNIN_HOME", path, 1);
    snprintf(path, sizeof path, "%s/defaults", root);
    setenv("TANNIN_DEFAULTS", path, 1);
    setenv("TANNIN_APPLE_GPU", "1", 0);
    atexit(remove_root);
}
