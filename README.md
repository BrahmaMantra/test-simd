# Clang Loop-Idiom 优化实验

这个 demo 用于测试 Clang 编译器的 loop-idiom 优化，观察它是否会将自研的"小块 memcpy"替换成内置的 `memcpy`。

## 文件说明

- `my_memcpy.h`: 自研的小块 memcpy 实现（参考 ClickHouse 的做法）
- `test.c`: 测试程序，包含功能测试和性能测试
- `simple_test.c`: 简单的测试代码，专门用于展示 loop-idiom 优化
- `Makefile`: 构建脚本，方便多次重复检查
- `analyze.sh`: 分析脚本，自动对比优化前后差异
- `ANALYSIS.md`: **详细的分析报告**（推荐阅读）
- `RESTRICT_ANALYSIS.md`: **__restrict 标记影响分析**（推荐阅读）
- `QUICKSTART.md`: 快速开始指南

## 使用方法

### 快速开始

```bash
# 完整检查（生成汇编、运行测试、查看结果）
make full_check

# 或者分步执行：
make          # 编译并生成所有文件
make simple_asm  # 生成简单测试的汇编代码
make analyze  # 运行分析脚本，对比优化前后差异
make perf_compare  # 运行性能测试
make view_my_memcpy  # 查看关键函数的汇编代码
```

### 📖 查看详细分析

**强烈推荐阅读**以下分析报告：

1. **[`ANALYSIS.md`](ANALYSIS.md)** - 完整的分析报告，包括：
   - 详细的汇编代码对比
   - Loop-Idiom 优化机制分析
   - 性能测试结果分析
   - 关键发现和结论

2. **[`RESTRICT_ANALYSIS.md`](RESTRICT_ANALYSIS.md)** - __restrict 标记影响分析，包括：
   - `__restrict` 标记如何触发 loop-idiom 优化
   - 汇编代码对比（无 restrict vs 有 restrict）
   - 性能测试结果对比
   - 最佳实践建议

3. **[`WHY_DIFFERENCE.md`](WHY_DIFFERENCE.md)** - 为什么加了 __restrict 后还有性能差异？包括：
   - 汇编代码详细对比
   - 额外检查的开销分析
   - 函数指针间接调用的影响
   - 性能差异的原因解释

### 常用命令

```bash
# 生成汇编代码并对比
make asm_compare

# 查看 my_memcpy 函数的汇编代码
make view_my_memcpy

# 运行性能测试
make perf_compare

# 查看反汇编（需要 objdump）
make disasm

# 测试所有优化级别
make test_all_opts

# 查看优化报告
make opt_report

# 清理生成的文件
make clean
```

## 实验目的

1. **观察 loop-idiom 优化**：检查 Clang 是否将循环实现的 memcpy 替换为内置函数
2. **对比汇编指令**：比较优化前后的汇编代码差异
3. **性能对比**：测试自研 memcpy 和标准 memcpy 的性能差异

## 测试规模

- **测试大小**: 640 字节（放大 10 倍）
- **迭代次数**: 100,000,000 次（放大 10 倍）
- **不同大小测试范围**: 80-1280 字节（放大 10 倍）

## 预期结果

在 O2/O3 优化级别下，Clang 的 loop-idiom 优化会：
- **识别简单的循环 memcpy 模式**：能够识别 `for (i=0; i<n; i++) d[i] = s[i]` 这样的模式
- **进行优化**：可能有两种优化方式：
  1. **内联向量化**：将循环优化成 SIMD 向量化代码（使用 `ldp q, stp q` 等指令）
  2. **替换为 memcpy 调用**：直接调用 `memcpy` 函数（在某些情况下）

### 实际观察

从实验结果来看：
- **O0（无优化）**：简单的逐字节循环，指令较多
- **O2/O3（优化）**：Clang 选择了**内联向量化**而不是调用 memcpy
  - 使用 SIMD 指令（如 `ldp q0, q1`）进行向量化复制
  - 对于大块数据（>=64字节）使用 64 字节向量化循环
  - 对于中等大小（8-64字节）使用 8 字节复制
  - 对于小块（<8字节）使用逐字节复制
- **`test_standard`（使用 `__builtin_memcpy`）**：直接跳转到 `memcpy` 函数

## 检查方法

1. **查看汇编代码**：
   ```bash
   make simple_asm  # 生成汇编文件
   make analyze     # 运行分析脚本
   ```

2. **手动查看**：
   - 查看 `simple_test_O0.s`（无优化）
   - 查看 `simple_test_O2.s`（O2 优化）
   - 对比两者的 `simple_memcpy` 函数

3. **性能测试**：
   ```bash
   make perf_compare  # 运行性能测试
   ```

## 关键发现

1. **Clang 的优化策略**：Clang 倾向于将循环内联优化成向量化代码，而不是调用 memcpy，这样可以：
   - 避免函数调用开销
   - 更好地进行内联优化
   - 针对具体大小进行优化

2. **向量化优化**：使用 SIMD 指令（如 ARM64 的 `ldp q, stp q`）可以一次复制 128 位（16字节），比逐字节复制快得多

3. **效率对比**：内联向量化代码通常比调用 memcpy 更高效，因为：
   - 没有函数调用开销
   - 编译器可以根据上下文进行更多优化
   - 可以针对特定大小进行特化

## 重要提示：性能测试的准确性

⚠️ **注意**：在性能测试中，如果发现自研 memcpy 的时间接近 0，这是因为编译器进行了**死代码消除**（Dead Code Elimination）。

### 问题原因

编译器发现循环的结果没有被使用（`dest` 在循环后没有被读取），因此把整个循环优化掉了，导致测试时间接近 0。

### 解决方案

测试代码中使用了 `volatile` 和内存屏障来防止编译器优化：

```c
volatile char *v_dest = (volatile char *)dest;
__asm__ __volatile__("" : : "r"(v_dest), "r"(v_src) : "memory");
```

这样可以确保循环真正被执行，测试结果准确。

### 修复后的测试结果

- **小块数据（80-320 字节）**：自研 memcpy 更快（15-24%）
- **中等大小（640 字节）**：两者性能接近
- **大块数据（1280 字节）**：两者性能几乎相同

