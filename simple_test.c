// 简单的测试，专门用于展示 loop-idiom 优化
// 这个版本更简单，让编译器更容易识别并替换为 memcpy

#include <stddef.h>

// 简单的循环 memcpy，应该被 loop-idiom 优化识别
void simple_memcpy(void *dest, const void *src, size_t n) {
    char *d = (char *)dest;
    const char *s = (const char *)src;
    for (size_t i = 0; i < n; ++i) {
        d[i] = s[i];
    }
}

// 使用指针递增的方式
void simple_memcpy_ptr(void *dest, const void *src, size_t n) {
    char *d = (char *)dest;
    const char *s = (const char *)src;
    while (n--) {
        *d++ = *s++;
    }
}

// 测试函数，调用 simple_memcpy
void test_simple(char *dest, const char *src, size_t n) {
    simple_memcpy(dest, src, n);
}

// 测试函数，调用标准 memcpy
void test_standard(char *dest, const char *src, size_t n) {
    __builtin_memcpy(dest, src, n);
}

