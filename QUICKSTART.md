# 快速开始指南

## 一键运行

```bash
# 完整检查：生成汇编、分析、性能测试
make full_check
```

## 分步执行

### 1. 生成汇编代码并分析

```bash
# 生成简单测试的汇编代码（O0, O2, O3）
make simple_asm

# 运行分析脚本，对比优化前后差异
make analyze
```

### 2. 查看汇编代码

```bash
# 查看关键函数的汇编代码
make view_my_memcpy

# 或者直接查看文件
cat simple_test_O0.s  # 无优化版本
cat simple_test_O2.s  # O2 优化版本
```

### 3. 性能测试

```bash
# 编译并运行性能测试
make perf_compare
```

## 关键发现

### O0（无优化）
- 简单的逐字节循环
- 每次循环执行：加载、比较、存储、递增
- 指令数：约 30 条

### O2/O3（优化）
- **向量化优化**：使用 SIMD 指令（`ldp q, stp q`）
- 一次复制 64 字节（4 个 128 位向量）
- 针对不同大小使用不同策略：
  - 大块（>=64字节）：64 字节向量化循环
  - 中等（8-64字节）：8 字节复制
  - 小块（<8字节）：逐字节复制
- 指令数：约 29 条（但每条指令处理更多数据）

### 优化效果

1. **识别 loop-idiom 模式**：Clang 成功识别了循环 memcpy 模式
2. **内联向量化**：选择内联向量化而不是调用 memcpy
3. **性能提升**：向量化代码比简单循环快得多

## 文件说明

- `simple_test.c`: 简单的测试代码，展示 loop-idiom 优化
- `test.c`: 完整的测试程序，包含性能测试
- `my_memcpy.h`: 自研的 memcpy 实现
- `analyze.sh`: 分析脚本，自动对比优化前后差异

## 常用命令速查

```bash
make clean          # 清理生成的文件
make simple_asm     # 生成汇编代码
make analyze        # 运行分析
make perf_compare   # 性能测试
make full_check     # 完整检查
```

