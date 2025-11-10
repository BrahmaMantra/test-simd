#include <stddef.h>
#include "my_memcpy.h"

// 测试函数，调用 my_memcpy（使用 my_memcpy.h 中的实现）
void test_my_memcpy(char *dest, const char *src, size_t n) {
    my_memcpy(dest, src, n);
}

// 测试函数，调用 my_memcpy_ptr（使用 my_memcpy.h 中的实现）
void test_my_memcpy_ptr(char *dest, const char *src, size_t n) {
    my_memcpy_ptr(dest, src, n);
}

// 测试函数，调用标准 memcpy
void test_std_memcpy(char *dest, const char *src, size_t n) {
    __builtin_memcpy(dest, src, n);
}

