#!/bin/bash
# secrets 检索工具 — 快速查找密钥/密码/账号
# 用法:
#   ./search.sh github          # 搜索包含 "github" 的文件
#   ./search.sh 阿里云           # 搜索中文
#   ./search.sh -l               # 列出所有分类
#   ./search.sh -t servers       # 按 tag 搜索
set -euo pipefail

SECRETS_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SECRETS_DIR"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

if [[ $# -eq 0 ]] || [[ "${1:-}" == "-h" ]] || [[ "${1:-}" == "--help" ]]; then
    cat << 'EOF'
用法:
  ./search.sh <keyword>     全文搜索关键词 (不区分大小写)
  ./search.sh -l            列出文件树
  ./search.sh -t <tag>     按 tag 搜索 (如: servers, work, accounts)
  ./search.sh -f <file>    查看指定文件内容
  ./search.sh -c <category> 按分类浏览 (personal/accounts/work/servers/credentials)

示例:
  ./search.sh github           → 搜索所有含 "github" 的条目
  ./search.sh 阿里云            → 搜索中文关键词
  ./search.sh -t servers       → 列出所有 tag=servers 的文件
  ./search.sh -t work -t vpn   → 同时匹配 work 和 vpn
  ./search.sh -c servers       → 浏览服务器目录
  ./search.sh -f accounts/github.yaml → 查看 GitHub 账号信息
EOF
    exit 0
fi

# 列出文件树
if [[ "${1:-}" == "-l" ]]; then
    echo -e "${BOLD}=== secrets 目录结构 ===${NC}"
    find . -type f \( -name "*.yaml" -o -name "*.yml" \) | sort | sed 's|^\./||' > /tmp/secrets_list.txt
    while IFS= read -r f; do
        tags=$(head -3 "$f" 2>/dev/null | grep "^# tags:" | sed 's/^# tags://' | xargs 2>/dev/null || true)
        desc=$(head -5 "$f" 2>/dev/null | grep "^# " | grep -v "^# tags:" | head -1 | sed 's/^# //' 2>/dev/null || true)
        printf "  ${GREEN}%-35s${NC} ${BLUE}[%s]${NC} %s\n" "$f" "$tags" "$desc" || true
    done < /tmp/secrets_list.txt
    rm -f /tmp/secrets_list.txt
    echo ""
    echo -e "${YELLOW}提示: 用 './search.sh <关键词>' 搜索内容${NC}"
    exit 0
fi

# 按 tag 搜索
if [[ "${1:-}" == "-t" ]]; then
    shift
    tag_pattern="${1:-}"
    if [[ -z "$tag_pattern" ]]; then
        echo "用法: ./search.sh -t <tag>"
        exit 1
    fi
    echo -e "${BOLD}=== tag 匹配: ${YELLOW}$tag_pattern${NC} ${BOLD}===${NC}"
    echo ""
    grep -rl "^# tags:.*${tag_pattern}" . --include="*.yaml" --include="*.yml" 2>/dev/null | while read f; do
        f_short="${f#./}"
        tags=$(head -3 "$f" | grep "^# tags:" | sed 's/^# tags://')
        echo -e "  ${GREEN}${f_short}${NC}  ${BLUE}[${tags}]${NC}"
    done
    exit 0
fi

# 查看指定文件
if [[ "${1:-}" == "-f" ]]; then
    shift
    file="${1:-}"
    if [[ -z "$file" ]]; then
        echo "用法: ./search.sh -f <文件名>"
        echo "示例: ./search.sh -f accounts/github.yaml"
        exit 1
    fi
    # 尝试模糊匹配
    matches=$(find . -name "*.yaml" | grep -i "$file" | head -5)
    if [[ -z "$matches" ]]; then
        echo "未找到匹配文件: $file"
        echo "提示: 用 ./search.sh -l 查看所有文件"
        exit 1
    fi
    for m in $matches; do
        echo -e "${BOLD}=== ${GREEN}${m#./}${NC} ${BOLD}===${NC}"
        cat "$m"
        echo ""
    done
    exit 0
fi

# 按分类浏览
if [[ "${1:-}" == "-c" ]]; then
    shift
    cat="${1:-}"
    if [[ -z "$cat" ]] || [[ ! -d "$cat" ]]; then
        echo "可用分类: personal, accounts, work, servers, credentials"
        exit 1
    fi
    echo -e "${BOLD}=== ${GREEN}${cat}/${NC} ${BOLD}===${NC}"
    echo ""
    find "$cat" -name "*.yaml" -o -name "*.yml" | sort | while read f; do
        echo -e "${BOLD}── ${f}${NC}"
        cat "$f"
        echo ""
    done
    exit 0
fi

# 全文搜索 (默认行为)
keyword="$*"
echo -e "${BOLD}=== 搜索: ${YELLOW}$keyword${NC} ${BOLD}===${NC}"
echo ""

grep -rin --color=always -i "$keyword" . --include="*.yaml" --include="*.yml" 2>/dev/null || echo "未找到匹配项。"
