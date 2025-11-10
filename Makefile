CC = clang
CFLAGS = -O2 -Wall -Wextra
CFLAGS_NO_OPT = -O0 -Wall -Wextra
CFLAGS_OPT3 = -O3 -Wall -Wextra

# 默认目标
all: test asm_compare perf_compare

# 编译可执行文件
test: test.c my_memcpy.h
	$(CC) $(CFLAGS) -o test test.c
	@echo "✓ 编译完成: test"

# 生成汇编代码（优化版本）
asm_compare: test.c my_memcpy.h
	@echo "=== 生成汇编代码（O2 优化）==="
	$(CC) $(CFLAGS) -S -o test_my_memcpy_O2.s test.c
	@echo "✓ 生成: test_my_memcpy_O2.s"
	
	$(CC) $(CFLAGS_OPT3) -S -o test_my_memcpy_O3.s test.c
	@echo "✓ 生成: test_my_memcpy_O3.s"
	
	$(CC) $(CFLAGS_NO_OPT) -S -o test_my_memcpy_O0.s test.c
	@echo "✓ 生成: test_my_memcpy_O0.s"
	
	@echo "\n=== 检查 loop-idiom 优化 ==="
	@echo "在 O2 优化中查找 memcpy 调用:"
	@grep -i "memcpy\|call" test_my_memcpy_O2.s | head -10 || echo "未找到 memcpy 调用"
	@echo "\n在 O3 优化中查找 memcpy 调用:"
	@grep -i "memcpy\|call" test_my_memcpy_O3.s | head -10 || echo "未找到 memcpy 调用"

# 性能对比
perf_compare: test
	@echo "=== 运行性能测试 ==="
	./test

# 查看特定函数的汇编代码
view_my_memcpy:
	@echo "=== my_memcpy 函数的汇编代码（O2）==="
	@grep -A 20 "my_memcpy:" test_my_memcpy_O2.s || echo "未找到函数"
	@echo "\n=== test_my_memcpy 函数的汇编代码（O2）==="
	@grep -A 30 "test_my_memcpy:" test_my_memcpy_O2.s || echo "未找到函数"

# 使用 objdump 查看反汇编（更详细）
disasm: test
	@echo "=== 反汇编 my_memcpy 函数（O2）==="
	objdump -d test | grep -A 30 "my_memcpy" || echo "未找到函数"

# 使用 llvm-objdump（如果可用）
llvm_disasm: test
	@echo "=== LLVM 反汇编 my_memcpy 函数（O2）==="
	llvm-objdump -d test | grep -A 30 "my_memcpy" || echo "未找到函数或 llvm-objdump 不可用"

# 检查优化报告（需要 -Rpass 标志）
opt_report:
	@echo "=== 编译并查看优化报告 ==="
	$(CC) $(CFLAGS) -Rpass=loop-vectorize -Rpass-missed=loop-vectorize \
	      -Rpass-analysis=loop-vectorize -c test.c -o test.o 2>&1 | \
	      grep -i "loop\|memcpy" || echo "未找到相关优化信息"

# 使用不同的优化标志测试
test_all_opts:
	@echo "=== 测试不同优化级别 ==="
	@for opt in O0 O1 O2 O3 Os Oz; do \
		echo "\n--- 优化级别: $$opt ---"; \
		$(CC) -$$opt -S -o test_$$opt.s test.c 2>&1 | head -5; \
		echo "生成: test_$$opt.s"; \
	done

# 清理
clean:
	rm -f test test.o
	rm -f *.s
	@echo "✓ 清理完成"

# my_memcpy 函数的汇编代码分析
my_memcpy_asm: my_memcpy.c
	@echo "=== 生成 my_memcpy 的汇编代码 ==="
	$(CC) $(CFLAGS_NO_OPT) -S -o my_memcpy_O0.s my_memcpy.c
	@echo "✓ 生成: my_memcpy_O0.s (无优化)"
	$(CC) $(CFLAGS) -S -o my_memcpy_O2.s my_memcpy.c
	@echo "✓ 生成: my_memcpy_O2.s (O2 优化)"
	$(CC) $(CFLAGS_OPT3) -S -o my_memcpy_O3.s my_memcpy.c
	@echo "✓ 生成: my_memcpy_O3.s (O3 优化)"
	@echo "\n=== 检查 loop-idiom 优化（my_memcpy）==="
	@echo "在 O2 优化中查找 memcpy 调用:"
	@grep -i "memcpy\|call\|b\s\+_memcpy" my_memcpy_O2.s | head -10 || echo "未找到 memcpy 调用"
	@echo "\n在 O3 优化中查找 memcpy 调用:"
	@grep -i "memcpy\|call\|b\s\+_memcpy" my_memcpy_O3.s | head -10 || echo "未找到 memcpy 调用"
	@echo "\n对比 O0 和 O2 的 my_memcpy 函数:"
	@echo "--- O0 (无优化) ---"
	@grep -A 15 "my_memcpy\|test_my_memcpy" my_memcpy_O0.s | head -20 || echo "未找到函数"
	@echo "\n--- O2 (优化) ---"
	@grep -A 15 "my_memcpy\|test_my_memcpy" my_memcpy_O2.s | head -20 || echo "未找到函数"

# 运行分析脚本
analyze: my_memcpy_asm
	@./analyze.sh

# 完整检查：生成所有文件并对比
full_check: clean all view_my_memcpy my_memcpy_asm
	@echo "\n=== 完整检查完成 ==="
	@echo "查看以下文件:"
	@echo "  - test_my_memcpy_O0.s (无优化)"
	@echo "  - test_my_memcpy_O2.s (O2 优化)"
	@echo "  - test_my_memcpy_O3.s (O3 优化)"
	@echo "  - my_memcpy_O0.s (my_memcpy 分析，无优化)"
	@echo "  - my_memcpy_O2.s (my_memcpy 分析，O2 优化)"
	@echo "  - my_memcpy_O3.s (my_memcpy 分析，O3 优化)"
	@echo "\n使用 'make view_my_memcpy' 查看关键函数汇编"
	@echo "使用 'make my_memcpy_asm' 查看 my_memcpy 的汇编分析"
	@echo "使用 'make analyze' 运行分析脚本"
	@echo "使用 'make perf_compare' 运行性能测试"

.PHONY: all test asm_compare perf_compare view_my_memcpy disasm llvm_disasm opt_report test_all_opts clean full_check my_memcpy_asm analyze

