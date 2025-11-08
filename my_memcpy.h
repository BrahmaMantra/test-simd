#ifndef MY_MEMCPY_H
#define MY_MEMCPY_H

#include <stddef.h>

// 自研的小块 memcpy 实现（参考 ClickHouse 的做法）
// 使用简单的循环实现，让 Clang 的 loop-idiom 优化能够识别并替换为内置 memcpy
static inline void my_memcpy(void *dest, const void *src, size_t n) {
    char *d = (char *)dest;
    const char *s = (const char *)src;
    for (size_t i = 0; i < n; ++i) {
        d[i] = s[i];
    }
}

// 另一个版本：使用指针递增的方式（也可能被优化）
static inline void my_memcpy_ptr(void *dest, const void *src, size_t n) {
    char *d = (char *)dest;
    const char *s = (const char *)src;
    for (size_t i = 0; i < n; ++i) {
        *d++ = *s++;
    }
}

#endif // MY_MEMCPY_H

