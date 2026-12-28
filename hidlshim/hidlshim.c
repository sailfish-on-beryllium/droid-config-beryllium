/* Shim for the vendor qcrild (beryllium).
 * convertCallV13ToV12 in libril-qc-hal-qmi.so calls
 * hidl_string::setToExternal(src, dst.size()) for historyInfo, and libhidl
 * then aborts on CHECK(data[size] == '\0'). Only in that case is the real
 * length used. */
typedef unsigned long size_t;
extern size_t strlen(const char *);
extern void *dlsym(void *, const char *);
extern int __android_log_print(int, const char *, const char *, ...);
#define RTLD_NEXT ((void *) -1L)
#define SYM "_ZN7android8hardware11hidl_string13setToExternalEPKcm"
typedef void (*set_ext_fn)(void *, const char *, size_t);
static set_ext_fn real_set_ext;

void shim_set_to_external(void *self, const char *data, size_t size) __asm__(SYM);
__attribute__((visibility("default")))
void shim_set_to_external(void *self, const char *data, size_t size)
{
    if (!real_set_ext)
        real_set_ext = (set_ext_fn) dlsym(RTLD_NEXT, SYM);
    if (data && data[size] != '\0') {
        size_t n = strlen(data);
        __android_log_print(5 /* WARN */, "hidlshim",
            "setToExternal: size %zu not NUL-terminated, using strlen %zu", size, n);
        size = n;
    }
    real_set_ext(self, data, size);
}
