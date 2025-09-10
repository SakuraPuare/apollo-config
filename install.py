#!/usr/bin/env python3
"""
创建硬链接脚本
获取当前目录下的所有文件，并为每个文件在../apollo*文件夹下创建硬链接
"""

import os
import sys
from pathlib import Path


def get_all_files(directory, subdir=None):
    """获取目录下的所有文件（递归）"""
    files = []
    current_script = Path(__file__).name  # 获取当前脚本文件名

    # 黑名单：要过滤掉的文件和目录
    file_blacklist = {
        current_script,  # 当前脚本
        '.gitignore',
        '.gitattributes',
        '.gitmodules',
        '.gitkeep',
        '.DS_Store',
        'Thumbs.db',
        'desktop.ini',
        '.vscode',
        '.idea',
        'node_modules',
        '__pycache__',
        '.pytest_cache',
        '.coverage',
        '.env',
        '.env.local',
        '.env.production',
        '.env.development'
    }

    # 目录黑名单
    dir_blacklist = {
        '.git',
        '.svn',
        '.hg',
        '.bzr',
        'node_modules',
        '__pycache__',
        '.pytest_cache',
        '.idea',
        'build',
        'dist',
        'target',
        'bin',
        'obj',
        '.gradle',
        '.mvn',
        'venv',
        'env',
        '.venv',
        '.env',
        'logs',
        'tmp',
        'temp',
        'cache',
        '.cache'
    }

    # 文件扩展名黑名单
    ext_blacklist = {
        '.pyc', '.pyo', '.pyd', '.so', '.dll', '.exe', '.bin',
        '.log', '.tmp', '.temp', '.swp', '.swo', '~'
    }

    # 如果指定了子目录，则只扫描该子目录
    if subdir:
        directory_path = Path(directory) / subdir
        if not directory_path.exists():
            return files
    else:
        directory_path = Path(directory)

    for file_path in directory_path.rglob('*'):
        # 跳过目录
        if file_path.is_dir():
            continue

        # 检查是否在黑名单目录中
        if any(part in dir_blacklist for part in file_path.parts):
            continue

        # 跳过黑名单文件
        if file_path.name in file_blacklist:
            continue

        # 检查文件扩展名是否在黑名单中
        if file_path.suffix in ext_blacklist:
            continue

        # 获取相对于当前目录的路径
        rel_path = file_path.relative_to(Path(directory))
        files.append(str(rel_path))

    return files


def find_apollo_directories():
    """查找上级目录中所有以apollo开头的文件夹"""
    current_dir = Path.cwd()
    parent_dir = current_dir.parent
    apollo_dirs = []

    # 黑名单：要过滤掉的目录
    black_list = {current_dir.name}  # 过滤掉当前目录

    for item in parent_dir.iterdir():
        if not item.is_dir():
            continue

        # 跳过黑名单目录
        if item.name in black_list:
            continue

        # 检查是否以apollo开头
        if item.name.startswith('apollo'):
            apollo_dirs.append(str(item))

    return apollo_dirs


def create_hardlink(source_file, target_file):
    """创建硬链接"""
    try:
        source_path = Path(source_file)
        target_path = Path(target_file)
        
        # 确保目标目录存在
        target_path.parent.mkdir(parents=True, exist_ok=True)

        # 如果目标文件已存在，先删除（包括软链接）
        if target_path.exists() or target_path.is_symlink():
            target_path.unlink()

        # 创建硬链接
        target_path.hardlink_to(source_path)
        print(f"✓ 创建硬链接: {target_file}")
        return True
    except OSError as e:
        print(f"✗ 创建硬链接失败: {target_file} - {e}")
        return False


def create_symlink(source_file, target_file):
    """创建软链接"""
    try:
        source_path = Path(source_file)
        target_path = Path(target_file)
        
        # 确保目标目录存在
        target_path.parent.mkdir(parents=True, exist_ok=True)

        # 如果目标文件已存在，先删除（包括软链接）
        if target_path.exists() or target_path.is_symlink():
            target_path.unlink()

        # 创建软链接
        target_path.symlink_to(source_path)
        print(f"✓ 创建软链接: {target_file}")
        return True
    except OSError as e:
        print(f"✗ 创建软链接失败: {target_file} - {e}")
        return False


def main():
    """主函数"""
    current_dir = Path.cwd()
    print(f"当前目录: {current_dir}")

    # 创建hard和soft子文件夹
    hard_dir = current_dir / "hard"
    soft_dir = current_dir / "soft"
    
    print("正在创建hard和soft子文件夹...")
    hard_dir.mkdir(exist_ok=True)
    soft_dir.mkdir(exist_ok=True)
    print(f"✓ 创建文件夹: {hard_dir}")
    print(f"✓ 创建文件夹: {soft_dir}")

    # 查找apollo*目录
    print("\n正在查找apollo*目录...")
    apollo_dirs = find_apollo_directories()

    if not apollo_dirs:
        print("未找到任何apollo*目录")
        return

    print(f"找到 {len(apollo_dirs)} 个apollo目录:")
    for apollo_dir in apollo_dirs:
        print(f"  - {apollo_dir}")

    # 扫描hard文件夹下的文件，创建硬链接
    print("\n正在扫描hard文件夹下的文件...")
    hard_files = get_all_files(current_dir, "hard")
    
    if hard_files:
        print(f"在hard文件夹中找到 {len(hard_files)} 个文件:")
        for file in hard_files:
            print(f"  - {file}")
        
        print("\n开始创建硬链接...")
        hard_success_count = 0
        hard_total_count = 0
        
        for file in hard_files:
            source_file = current_dir / file
            
            for apollo_dir in apollo_dirs:
                # 移除hard/前缀，因为目标路径不需要这个前缀
                target_file_path = file.replace("hard/", "", 1) if file.startswith("hard/") else file
                target_file = Path(apollo_dir) / target_file_path
                hard_total_count += 1
                
                if create_hardlink(source_file, target_file):
                    hard_success_count += 1
        
        print(f"硬链接完成! 成功创建 {hard_success_count}/{hard_total_count} 个硬链接")
    else:
        print("hard文件夹下没有找到任何文件")

    # 扫描soft文件夹下的文件，创建软链接
    print("\n正在扫描soft文件夹下的文件...")
    soft_files = get_all_files(current_dir, "soft")
    
    if soft_files:
        print(f"在soft文件夹中找到 {len(soft_files)} 个文件:")
        for file in soft_files:
            print(f"  - {file}")
        
        print("\n开始创建软链接...")
        soft_success_count = 0
        soft_total_count = 0
        
        for file in soft_files:
            source_file = current_dir / file
            
            for apollo_dir in apollo_dirs:
                # 移除soft/前缀，因为目标路径不需要这个前缀
                target_file_path = file.replace("soft/", "", 1) if file.startswith("soft/") else file
                target_file = Path(apollo_dir) / target_file_path
                soft_total_count += 1
                
                if create_symlink(source_file, target_file):
                    soft_success_count += 1
        
        print(f"软链接完成! 成功创建 {soft_success_count}/{soft_total_count} 个软链接")
    else:
        print("soft文件夹下没有找到任何文件")

    # 总结
    total_success = (hard_success_count if 'hard_success_count' in locals() else 0) + (soft_success_count if 'soft_success_count' in locals() else 0)
    total_count = (hard_total_count if 'hard_total_count' in locals() else 0) + (soft_total_count if 'soft_total_count' in locals() else 0)
    
    print(f"\n总体完成! 成功创建 {total_success}/{total_count} 个链接")
    
    if total_success < total_count:
        print("部分链接创建失败，请检查权限和磁盘空间")


if __name__ == "__main__":
    main()
