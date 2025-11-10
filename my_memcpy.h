#ifndef MY_MEMCPY_H
#define MY_MEMCPY_H

#include <stddef.h>

// 自研的小块 memcpy 实现（参考 ClickHouse 的做法）
// 使用 SIMD 指令，尝试触发向量化优化
#include <arm_neon.h>

static inline void my_memcpy(void *__restrict dest, const void *__restrict src, size_t n) {
    char *__restrict d = (char *__restrict)dest;
    const char *__restrict s = (const char *__restrict)src;
    
    // 使用 16 字节对齐的 SIMD 复制（参考 ClickHouse 的实现）
    // 使用内存屏障阻止 loop-idiom 优化，强制使用 SIMD
    while (n >= 16) {
        uint8x16_t v = vld1q_u8((const uint8_t *)s);
        vst1q_u8((uint8_t *)d, v);
        d += 16;
        s += 16;
        n -= 16;
        // 内存屏障：阻止编译器将循环优化为 memcpy 调用
        __asm__ __volatile__("" : : : "memory");
    }
    
    // 处理剩余字节
    while (n > 0) {
        *d++ = *s++;
        --n;
    }
}
// inline void memcpySmallAllowReadWriteOverflow15Impl(char* __restrict dst,
//     const char* __restrict src,
//     ssize_t n) {
// while (n > 0) {
// _mm_storeu_si128(reinterpret_cast<__m128i*>(dst),
// _mm_loadu_si128(reinterpret_cast<const __m128i*>(src)));

// dst += 16;
// src += 16;
// n -= 16;
// }
// }

// // 带 __restrict 标记的版本：告诉编译器指针不会重叠，允许更激进的优化
// static inline void my_memcpy_restrict(void *__restrict dest, const void *__restrict src, size_t n) {
//     char *__restrict d = (char *__restrict)dest;
//     const char *__restrict s = (const char *__restrict)src;
//     for (size_t i = 0; i < n; ++i) {
//         d[i] = s[i];
//     }
// }

// 另一个版本：使用指针递增的方式（也可能被优化）
static inline void my_memcpy_ptr(void *dest, const void *src, size_t n) {
    char *d = (char *)dest;
    const char *s = (const char *)src;
    for (size_t i = 0; i < n; ++i) {
        *d++ = *s++;
    }
}

#endif // MY_MEMCPY_H

