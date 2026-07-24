#!/usr/bin/env bash
#
# verify.sh — Macro-Courses 质量验证脚本
#
# 用法:
#   bash scripts/verify.sh --depth         课程均行检查
#   bash scripts/verify.sh --skip          搜索空节占位（略）
#   bash scripts/verify.sh --details       自测答案折叠覆盖率
#   bash scripts/verify.sh --completeness  S/R/E/F/V 文件存在性
#   bash scripts/verify.sh --all           运行全部检查
#
# 要求: 从 Macro-Courses 根目录运行

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

PASS="${GREEN}✅${NC}"
FAIL="${RED}❌${NC}"
WARN="${YELLOW}⚠️${NC}"

# 汇总计数
TOTAL_PASS=0
TOTAL_FAIL=0
TOTAL_WARN=0

# -------------------------------------------------------
# 辅助: 收集课程列表
# -------------------------------------------------------
collect_courses() {
    # 在所有 Phase-X 下找到 CODE-中文名 目录（深度3，在族目录下）
    for phase_dir in "$ROOT_DIR"/Phase-A "$ROOT_DIR"/Phase-B "$ROOT_DIR"/Phase-C; do
        if [ -d "$phase_dir" ]; then
            find "$phase_dir" -mindepth 2 -maxdepth 2 -type d -name "*-*" 2>/dev/null | sort
        fi
    done
}

# 提取课程代码 (如 MA01, IF01, CG 等)
extract_code() {
    local dirname
    dirname=$(basename "$1")
    # CODE 部分: 取第一个 '-' 之前的内容
    echo "${dirname%%-*}"
}

# 提取课程中文名
extract_cname() {
    local dirname
    dirname=$(basename "$1")
    # 中文名部分: 取第一个 '-' 之后的内容
    echo "${dirname#*-}"
}

# 获取 lesson 文件列表
get_lessons() {
    local course_dir="$1"
    find "$course_dir/lessons" -maxdepth 1 -name "L*.md" -type f 2>/dev/null | sort
}

# -------------------------------------------------------
# --depth: 课程均行检查
# -------------------------------------------------------
check_depth() {
    echo ""
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${CYAN}  --depth: 课程行数深度检查${NC}"
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    printf "  %-8s %-30s %6s %8s %6s  %s\n" "代码" "课程" "节数" "均行" "最低" "判定"
    printf "  %-8s %-30s %6s %8s %6s  %s\n" "------" "------------------------------" "------" "--------" "------" "------"

    local grand_total_lines=0
    local grand_total_lessons=0
    local pass_count=0
    local warn_count=0
    local fail_count=0

    while IFS= read -r course_dir; do
        [ -z "$course_dir" ] && continue
        local code
        code=$(extract_code "$course_dir")
        local cname
        cname=$(extract_cname "$course_dir")

        local lessons
        lessons=$(get_lessons "$course_dir")
        local lesson_count
        lesson_count=$(echo "$lessons" | grep -c "L.*\.md" || true)

        if [ "$lesson_count" -eq 0 ]; then
            printf "  %-8s %-30s %6s %8s %6s  %s\n" "$code" "$cname" "0" "-" "-" "${WARN} 无 lesson"
            warn_count=$((warn_count + 1))
            continue
        fi

        local total_lines=0
        local min_lines=999999
        while IFS= read -r lf; do
            [ -z "$lf" ] && continue
            local lines
            lines=$(wc -l < "$lf" | tr -d ' ')
            total_lines=$((total_lines + lines))
            if [ "$lines" -lt "$min_lines" ]; then
                min_lines=$lines
            fi
        done <<< "$lessons"

        grand_total_lines=$((grand_total_lines + total_lines))
        grand_total_lessons=$((grand_total_lessons + lesson_count))

        local avg
        avg=$((total_lines / lesson_count))

        local verdict=""
        if [ "$avg" -ge 300 ] && [ "$min_lines" -ge 200 ]; then
            verdict="${PASS} A级"
            pass_count=$((pass_count + 1))
        elif [ "$avg" -ge 300 ] && [ "$min_lines" -lt 200 ]; then
            verdict="${WARN} 均行达标但单节<200"
            warn_count=$((warn_count + 1))
        elif [ "$avg" -ge 200 ]; then
            verdict="${WARN} B级（均行<300）"
            warn_count=$((warn_count + 1))
        else
            verdict="${FAIL} 均行<200"
            fail_count=$((fail_count + 1))
        fi

        printf "  %-8s %-30s %6d %8d %6d  %b\n" "$code" "$cname" "$lesson_count" "$avg" "$min_lines" "$verdict"
    done <<< "$(collect_courses)"

    echo ""
    echo -e "  ${BOLD}── 汇总 ──${NC}"

    local overall_avg="N/A"
    if [ "$grand_total_lessons" -gt 0 ]; then
        overall_avg=$((grand_total_lines / grand_total_lessons))
    fi

    echo -e "  总课程数: $(collect_courses | grep -c .)  |  总节数: ${grand_total_lessons}  |  全局均行: ${overall_avg}"
    printf "  ${GREEN}通过: %d${NC}  |  ${YELLOW}警告: %d${NC}  |  ${RED}失败: %d${NC}\n" "$pass_count" "$warn_count" "$fail_count"

    if [ "$fail_count" -gt 0 ]; then
        echo -e "  ${RED}结论: 存在行数不达标课程，不可发布。${NC}"
        TOTAL_FAIL=$((TOTAL_FAIL + 1))
    elif [ "$warn_count" -gt 0 ]; then
        echo -e "  ${YELLOW}结论: 行数达标但存在改进空间。${NC}"
        TOTAL_WARN=$((TOTAL_WARN + 1))
    else
        echo -e "  ${GREEN}结论: 全部课程行数达标。${NC}"
        TOTAL_PASS=$((TOTAL_PASS + 1))
    fi
    echo ""
}

# -------------------------------------------------------
# --skip: 空节占位检查
# -------------------------------------------------------
check_skip() {
    echo ""
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${CYAN}  --skip: 空节占位（略）检查${NC}"
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    printf "  %-8s %-30s %s\n" "代码" "课程" "判定"
    printf "  %-8s %-30s %s\n" "------" "------------------------------" "------"

    local has_skip=0
    local pass_count=0
    local fail_count=0

    while IFS= read -r course_dir; do
        [ -z "$course_dir" ] && continue
        local code
        code=$(extract_code "$course_dir")
        local cname
        cname=$(extract_cname "$course_dir")

        local lessons
        lessons=$(get_lessons "$course_dir")

        local skip_files=""
        if [ -d "$course_dir/lessons" ]; then
            skip_files=$(grep -rl "（略）" "$course_dir/lessons" 2>/dev/null || true)
        fi

        if [ -n "$skip_files" ]; then
            local skip_count
            skip_count=$(echo "$skip_files" | grep -c "." || true)
            printf "  %-8s %-30s %s\n" "$code" "$cname" "${FAIL} 发现 ${skip_count} 处（略）"
            echo "$skip_files" | while IFS= read -r sf; do
                [ -n "$sf" ] && echo -e "    → $(basename "$sf")"
            done
            fail_count=$((fail_count + 1))
            has_skip=1
        else
            if [ -z "$lessons" ]; then
                printf "  %-8s %-30s %s\n" "$code" "$cname" "${WARN} 无 lesson 文件"
            else
                printf "  %-8s %-30s %s\n" "$code" "$cname" "${PASS}"
                pass_count=$((pass_count + 1))
            fi
        fi
    done <<< "$(collect_courses)"

    echo ""
    printf "  ${GREEN}通过: %d${NC}  |  ${RED}失败: %d${NC}\n" "$pass_count" "$fail_count"

    if [ "$has_skip" -eq 1 ]; then
        echo -e "  ${RED}结论: 存在（略）占位，必须全部填实。${NC}"
        TOTAL_FAIL=$((TOTAL_FAIL + 1))
    else
        echo -e "  ${GREEN}结论: 未发现（略）占位。${NC}"
        TOTAL_PASS=$((TOTAL_PASS + 1))
    fi
    echo ""
}

# -------------------------------------------------------
# --details: 自测答案折叠检查
# -------------------------------------------------------
check_details() {
    echo ""
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${CYAN}  --details: §7 自测答案 <details> 折叠覆盖率${NC}"
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    printf "  %-8s %-30s %6s %6s %7s  %s\n" "代码" "课程" "总节" "有折叠" "覆盖率" "判定"
    printf "  %-8s %-30s %6s %6s %7s  %s\n" "------" "------------------------------" "------" "------" "-------" "------"

    local pass_count=0
    local warn_count=0
    local fail_count=0
    local total_with_details=0
    local total_lessons_all=0

    while IFS= read -r course_dir; do
        [ -z "$course_dir" ] && continue
        local code
        code=$(extract_code "$course_dir")
        local cname
        cname=$(extract_cname "$course_dir")

        local lessons
        lessons=$(get_lessons "$course_dir")
        local lesson_count
        lesson_count=$(echo "$lessons" | grep -c "L.*\.md" || true)

        if [ "$lesson_count" -eq 0 ]; then
            printf "  %-8s %-30s %6s %6s %7s  %s\n" "$code" "$cname" "0" "-" "-" "${WARN} 无 lesson"
            warn_count=$((warn_count + 1))
            continue
        fi

        local with_details=0
        if [ "$lesson_count" -gt 0 ]; then
            with_details=$(grep -rl "<details>" "$course_dir/lessons" 2>/dev/null | wc -l | tr -d ' ')
        fi

        total_with_details=$((total_with_details + with_details))
        total_lessons_all=$((total_lessons_all + lesson_count))

        local coverage=0
        if [ "$lesson_count" -gt 0 ]; then
            coverage=$(( with_details * 100 / lesson_count ))
        fi

        local verdict=""
        if [ "$coverage" -ge 90 ]; then
            verdict="${PASS}"
            pass_count=$((pass_count + 1))
        elif [ "$coverage" -ge 50 ]; then
            verdict="${WARN}"
            warn_count=$((warn_count + 1))
        else
            verdict="${FAIL}"
            fail_count=$((fail_count + 1))
        fi

        printf "  %-8s %-30s %6d %6d %6d%%  %b\n" "$code" "$cname" "$lesson_count" "$with_details" "$coverage" "$verdict"
    done <<< "$(collect_courses)"

    echo ""
    local global_coverage=0
    if [ "$total_lessons_all" -gt 0 ]; then
        global_coverage=$(( total_with_details * 100 / total_lessons_all ))
    fi
    echo -e "  全局覆盖率: ${global_coverage}%  (${total_with_details}/${total_lessons_all})"
    printf "  ${GREEN}通过(>=90%%): %d${NC}  |  ${YELLOW}警告(>=50%%): %d${NC}  |  ${RED}失败(<50%%): %d${NC}\n" "$pass_count" "$warn_count" "$fail_count"

    if [ "$fail_count" -gt 0 ]; then
        echo -e "  ${RED}结论: 存在课程 details 覆盖率严重不足。${NC}"
        TOTAL_FAIL=$((TOTAL_FAIL + 1))
    elif [ "$global_coverage" -lt 90 ]; then
        echo -e "  ${YELLOW}结论: 全局覆盖率 < 90%，需补充 details 折叠。${NC}"
        TOTAL_WARN=$((TOTAL_WARN + 1))
    else
        echo -e "  ${GREEN}结论: 自测答案折叠覆盖率达标。${NC}"
        TOTAL_PASS=$((TOTAL_PASS + 1))
    fi
    echo ""
}

# -------------------------------------------------------
# --completeness: S/R/E/F/V 文件存在性检查
# -------------------------------------------------------
check_completeness() {
    echo ""
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${CYAN}  --completeness: S/R/E/F/V 文件骨架检查${NC}"
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "  S = syllabus.md  R = README.md  E = examples/ (>=2 files)"
    echo -e "  F = references/README.md  V = review-checklist.md"
    echo ""
    printf "  %-8s %-30s %s %s %s %s %s  %s\n" "代码" "课程" "S" "R" "E" "F" "V" "判定"
    printf "  %-8s %-30s %s %s %s %s %s  %s\n" "------" "------------------------------" "--" "--" "--" "--" "--" "------"

    local pass_count=0
    local fail_count=0
    local warn_count=0

    while IFS= read -r course_dir; do
        [ -z "$course_dir" ] && continue
        local code
        code=$(extract_code "$course_dir")
        local cname
        cname=$(extract_cname "$course_dir")

        # S: syllabus.md
        local s_ok="${PASS}"
        [ -f "$course_dir/syllabus.md" ] || s_ok="${FAIL}"

        # R: README.md
        local r_ok="${PASS}"
        [ -f "$course_dir/README.md" ] || r_ok="${FAIL}"

        # E: examples/ with >= 2 files
        local e_ok="${PASS}"
        local example_count=0
        if [ -d "$course_dir/examples" ]; then
            example_count=$(find "$course_dir/examples" -maxdepth 1 -type f | wc -l | tr -d ' ')
        fi
        if [ "$example_count" -lt 2 ]; then
            e_ok="${FAIL}"
        fi

        # F: references/README.md
        local f_ok="${PASS}"
        [ -f "$course_dir/references/README.md" ] || f_ok="${FAIL}"

        # V: review-checklist.md
        local v_ok="${PASS}"
        [ -f "$course_dir/review-checklist.md" ] || v_ok="${FAIL}"

        # 综合判定
        local all_ok=1
        if [ "$s_ok" = "${FAIL}" ]; then all_ok=0; fi
        if [ "$r_ok" = "${FAIL}" ]; then all_ok=0; fi
        if [ "$e_ok" = "${FAIL}" ]; then all_ok=0; fi
        if [ "$f_ok" = "${FAIL}" ]; then all_ok=0; fi
        if [ "$v_ok" = "${FAIL}" ]; then all_ok=0; fi

        local verdict=""
        if [ "$all_ok" -eq 1 ]; then
            verdict="${PASS} 完整"
            pass_count=$((pass_count + 1))
        else
            # 统计缺失项
            local missing=""
            [ "$s_ok" = "${FAIL}" ] && missing="${missing}S"
            [ "$r_ok" = "${FAIL}" ] && missing="${missing}R"
            [ "$e_ok" = "${FAIL}" ] && missing="${missing}E"
            [ "$f_ok" = "${FAIL}" ] && missing="${missing}F"
            [ "$v_ok" = "${FAIL}" ] && missing="${missing}V"
            verdict="${FAIL} 缺:${missing}"
            fail_count=$((fail_count + 1))
        fi

        printf "  %-8s %-30s %b %b %b %b %b  %b\n" "$code" "$cname" "$s_ok" "$r_ok" "$e_ok" "$f_ok" "$v_ok" "$verdict"
    done <<< "$(collect_courses)"

    echo ""
    printf "  ${GREEN}完整: %d${NC}  |  ${RED}缺失: %d${NC}\n" "$pass_count" "$fail_count"

    if [ "$fail_count" -gt 0 ]; then
        echo -e "  ${RED}结论: 存在课程骨架文件缺失。${NC}"
        TOTAL_FAIL=$((TOTAL_FAIL + 1))
    else
        echo -e "  ${GREEN}结论: 全部课程 S/R/E/F/V 文件就位。${NC}"
        TOTAL_PASS=$((TOTAL_PASS + 1))
    fi
    echo ""
}

# -------------------------------------------------------
# --all: 全部检查
# -------------------------------------------------------
check_all() {
    echo ""
    echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BOLD}${CYAN}║     Macro-Courses 全量质量验证                          ║${NC}"
    echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"

    check_depth
    check_skip
    check_details
    check_completeness

    echo ""
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${CYAN}  全量检查总结${NC}"
    echo -e "${BOLD}${CYAN}═══════════════════════════════════════════════════════════${NC}"
    printf "  ${GREEN}通过: %d${NC}  |  ${YELLOW}警告: %d${NC}  |  ${RED}失败: %d${NC}\n" "$TOTAL_PASS" "$TOTAL_WARN" "$TOTAL_FAIL"

    if [ "$TOTAL_FAIL" -gt 0 ]; then
        echo ""
        echo -e "  ${RED}${BOLD}结论: 存在未通过项，不满足发布条件。${NC}"
        echo -e "  ${RED}施工者必须解决所有 ❌ 项后，才能将课程状态更新为\"A级\"。${NC}"
        echo ""
        exit 1
    elif [ "$TOTAL_WARN" -gt 0 ]; then
        echo ""
        echo -e "  ${YELLOW}${BOLD}结论: 全部硬性指标通过，但存在改进空间。${NC}"
        echo -e "  ${YELLOW}建议解决 ⚠️ 项后再提交\"A级\"。${NC}"
        echo ""
        exit 0
    else
        echo ""
        echo -e "  ${GREEN}${BOLD}结论: 全部检查通过！可以标记为\"A级\"并提交 PR。${NC}"
        echo ""
        exit 0
    fi
}

# -------------------------------------------------------
# 帮助信息
# -------------------------------------------------------
show_help() {
    echo "用法: bash scripts/verify.sh [选项]"
    echo ""
    echo "选项:"
    echo "  --depth          课程均行检查 (>=300 A级, >=200 B级)"
    echo "  --skip           空节占位检查 (搜索（略）)"
    echo "  --details        自测答案折叠覆盖率检查 (>=90%)"
    echo "  --completeness   S/R/E/F/V 文件骨架检查"
    echo "  --all            运行全部检查"
    echo "  --help           显示此帮助"
    echo ""
    echo "从 Macro-Courses 根目录运行:"
    echo "  cd Macro-Courses && bash scripts/verify.sh --all"
}

# -------------------------------------------------------
# 入口
# -------------------------------------------------------
case "${1:-}" in
    --depth)
        check_depth
        ;;
    --skip)
        check_skip
        ;;
    --details)
        check_details
        ;;
    --completeness)
        check_completeness
        ;;
    --all)
        check_all
        ;;
    --help|"")
        show_help
        ;;
    *)
        echo "未知选项: $1"
        show_help
        exit 1
        ;;
esac
