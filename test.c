#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <time.h>
#include "my_memcpy.h"

#define TEST_SIZE 640
#define ITERATIONS 100000000
#define MAX_SIZE 128

// 测试函数：使用自研的 memcpy
void test_my_memcpy(char *dest, const char *src, size_t n) {
    my_memcpy(dest, src, n);
}

// 测试函数：使用标准库的 memcpy
void test_std_memcpy(char *dest, const char *src, size_t n) {
    memcpy(dest, src, n);
}

// 性能测试
double benchmark(void (*func)(char *, const char *, size_t), 
                 char *dest, const char *src, size_t n, int iterations) {
    // 使用 volatile 和内存屏障防止编译器优化掉循环
    volatile char *v_dest = (volatile char *)dest;
    volatile const char *v_src = (volatile const char *)src;
    
    clock_t start = clock();
    for (int i = 0; i < iterations; ++i) {
        func((char *)v_dest, (const char *)v_src, n);
        // 内存屏障：确保循环被执行，防止编译器优化
        __asm__ __volatile__("" : : "r"(v_dest), "r"(v_src) : "memory");
    }
    clock_t end = clock();
    return ((double)(end - start)) / CLOCKS_PER_SEC;
}

int main() {
    char src[TEST_SIZE] = "This is a test string for memcpy comparison.";
    char dest1[TEST_SIZE] = {0};
    char dest2[TEST_SIZE] = {0};
    
    // 功能测试
    printf("=== 功能测试 ===\n");
    test_my_memcpy(dest1, src, TEST_SIZE);
    test_std_memcpy(dest2, src, TEST_SIZE);
    
    printf("自研 memcpy 结果: %s\n", dest1);
    printf("标准 memcpy 结果: %s\n", dest2);
    printf("结果是否一致: %s\n\n", memcmp(dest1, dest2, TEST_SIZE) == 0 ? "是" : "否");
    
    // 性能测试
    printf("=== 性能测试 (迭代 %d 次) ===\n", ITERATIONS);
    
    // double time_my = benchmark(test_my_memcpy, dest1, src, TEST_SIZE, ITERATIONS);
    // double time_std = benchmark(test_std_memcpy, dest2, src, TEST_SIZE, ITERATIONS);
    
    // printf("自研 memcpy 耗时: %.6f 秒\n", time_my);
    // printf("标准 memcpy 耗时: %.6f 秒\n", time_std);
    
    
    // 测试不同大小
    printf("\n=== 不同大小的性能对比 ===\n");
    for (size_t size = 8; size <= MAX_SIZE; size += 2) {
        char small_src[MAX_SIZE] = {0};
        char small_dest1[MAX_SIZE] = {0};
        char small_dest2[MAX_SIZE] = {0};
        
        // 初始化数据
        for (size_t i = 0; i < size; ++i) {
            small_src[i] = (char)(i % 256);
        }
        
        double t1 = benchmark(test_my_memcpy, small_dest1, small_src, size, ITERATIONS);
        double t2 = benchmark(test_std_memcpy, small_dest2, small_src, size, ITERATIONS);
        
        printf("大小 %3zu 字节: 自研=%.6fs, 标准=%.6fs, 比率=%.2f\n", 
               size, t1, t2, t1 / t2);
    }
    
    return 0;
}

