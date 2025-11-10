#!/bin/bash
# 分析脚本：对比优化前后的汇编代码差异

echo "=== Clang Loop-Idiom 优化分析 (my_memcpy) ==="
echo ""

# 检查文件是否存在
if [ ! -f "my_memcpy_O0.s" ] || [ ! -f "my_memcpy_O2.s" ]; then
    echo "错误: 请先运行 'make my_memcpy_asm' 生成汇编文件"
    exit 1
fi

echo "1. 对比 my_memcpy 函数（O0 vs O2）"
echo "----------------------------------------"
echo ""
echo "--- O0 (无优化): 简单的循环实现 ---"
grep -A 40 "test_my_memcpy:" my_memcpy_O0.s | head -45 || grep -A 40 "my_memcpy:" my_memcpy_O0.s | head -45
echo ""
echo "--- O2 (优化): 向量化优化或 memcpy 调用 ---"
grep -A 40 "test_my_memcpy:" my_memcpy_O2.s | head -45 || grep -A 40 "my_memcpy:" my_memcpy_O2.s | head -45
echo ""

echo "2. 检查是否调用了 memcpy"
echo "----------------------------------------"
echo ""
echo "在 O2 优化中查找 memcpy 调用:"
if grep -q "b.*memcpy\|call.*memcpy\|bl.*memcpy" my_memcpy_O2.s; then
    grep "b.*memcpy\|call.*memcpy\|bl.*memcpy" my_memcpy_O2.s | head -5
    echo "✓ 发现 memcpy 调用"
else
    echo "✗ 未发现直接调用 memcpy"
    echo "  说明: Clang 可能选择了内联优化而不是调用 memcpy"
fi
echo ""

echo "3. 检查向量化指令（SIMD）"
echo "----------------------------------------"
echo ""
echo "在 O2 优化中查找 SIMD 指令 (ldp q, stp q):"
if grep -q "ldp.*q\|stp.*q" my_memcpy_O2.s; then
    echo "✓ 发现向量化指令:"
    grep "ldp.*q\|stp.*q" my_memcpy_O2.s | head -10
    echo ""
    echo "说明: Clang 将循环优化成了 SIMD 向量化代码，这通常比调用 memcpy 更高效"
else
    echo "✗ 未发现向量化指令"
fi
echo ""

echo "4. 对比 test_std_memcpy (使用标准 memcpy)"
echo "----------------------------------------"
echo ""
echo "test_std_memcpy 函数 (应该直接调用 memcpy):"
grep -A 5 "test_std_memcpy:" my_memcpy_O2.s || echo "未找到函数"
echo ""

echo "5. 统计信息"
echo "----------------------------------------"
echo ""
echo "O0 版本 test_my_memcpy 指令数:"
grep -A 40 "test_my_memcpy:" my_memcpy_O0.s | grep -c "^\s*[a-z]" || echo "0"
echo ""
echo "O2 版本 test_my_memcpy 指令数:"
grep -A 40 "test_my_memcpy:" my_memcpy_O2.s | grep -c "^\s*[a-z]" || echo "0"
echo ""

echo "=== 分析完成 ==="
echo ""
echo "结论:"
echo "- O0: 简单的逐字节循环"
echo "- O2: 可能被优化为向量化代码或直接调用 memcpy（取决于 __restrict 标记）"
echo "- test_std_memcpy: 直接调用 memcpy"

