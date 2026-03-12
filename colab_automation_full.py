#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
结合 Playwright 和 Web Scraping 的 Colab 自动化脚本
可以"看懂"页面内容并进行智能操作
"""

import asyncio
import json
from playwright.async_api import async_playwright
from bs4 import BeautifulSoup

class ColabAutomation:
    def __init__(self):
        self.browser = None
        self.page = None
        self.colab_url = 'https://colab.research.google.com/'
        
    async def start(self):
        """启动浏览器"""
        print("🚀 启动浏览器...")
        playwright = await async_playwright().start()
        self.browser = await playwright.chromium.launch(
            headless=False,
            slow_mo=100
        )
        self.page = await self.browser.new_page(
            viewport={'width': 1920, 'height': 1080}
        )
        print("✅ 浏览器已启动")
        
    async def analyze_page(self):
        """分析当前页面内容"""
        print("\n📊 分析页面内容...")
        
        # 获取页面 HTML
        html = await self.page.content()
        soup = BeautifulSoup(html, 'html.parser')
        
        # 提取关键信息
        title = soup.find('title')
        title_text = title.get_text() if title else 'No title'
        
        # 查找按钮和链接
        buttons = soup.find_all('button')
        links = soup.find_all('a')
        
        print(f"页面标题: {title_text}")
        print(f"找到 {len(buttons)} 个按钮")
        print(f"找到 {len(links)} 个链接")
        
        # 提取可见文本
        visible_text = soup.get_text(separator='\n', strip=True)
        
        return {
            'title': title_text,
            'button_count': len(buttons),
            'link_count': len(links),
            'visible_text': visible_text[:1000]  # 前1000字符
        }
        
    async def open_colab(self):
        """打开 Google Colab"""
        print(f"\n🌐 打开 {self.colab_url}")
        await self.page.goto(self.colab_url, wait_until='networkidle')
        await asyncio.sleep(3)
        
        # 分析页面
        page_info = await self.analyze_page()
        print(f"\n页面信息: {json.dumps(page_info, indent=2, ensure_ascii=False)}")
        
    async def upload_notebook(self, notebook_path):
        """上传笔记本文件"""
        print("\n📁 准备上传笔记本...")
        
        # 点击"文件"菜单
        try:
            # 尝试多种选择器
            selectors = [
                '[data-tooltip-id="file-menu-tooltip"]',
                'text=文件',
                'text=File',
                '[aria-label="File"]'
            ]
            
            for selector in selectors:
                try:
                    await self.page.click(selector, timeout=2000)
                    print(f"✅ 点击菜单: {selector}")
                    break
                except:
                    continue
                    
            await asyncio.sleep(1)
            
            # 点击"上传笔记本"
            upload_selectors = [
                'text=上传笔记本',
                'text=Upload notebook',
                '[role="menuitem"]:has-text("Upload")'
            ]
            
            for selector in upload_selectors:
                try:
                    await self.page.click(selector, timeout=2000)
                    print(f"✅ 点击上传: {selector}")
                    break
                except:
                    continue
                    
            print(f"\n⚠️ 请手动选择文件: {notebook_path}")
            print("等待 15 秒供您选择文件...")
            await asyncio.sleep(15)
            
        except Exception as e:
            print(f"❌ 上传过程出错: {e}")
            
    async def run_all_cells(self):
        """运行所有单元格"""
        print("\n▶️ 准备运行单元格...")
        
        try:
            # 查找运行按钮或使用快捷键
            # 在 Colab 中，可以使用 Ctrl+F9 运行所有单元格
            await self.page.keyboard.press('Control+F9')
            print("✅ 已发送运行所有单元格命令 (Ctrl+F9)")
            
            print("\n⏳ 等待转换完成（约 5-10 分钟）...")
            print("您可以观察浏览器窗口查看进度")
            
            # 等待转换完成
            await asyncio.sleep(300)  # 5 分钟
            
        except Exception as e:
            print(f"❌ 运行单元格出错: {e}")
            
    async def monitor_progress(self):
        """监控转换进度"""
        print("\n📈 监控转换进度...")
        
        for i in range(10):  # 监控 10 次，每次 30 秒
            await asyncio.sleep(30)
            
            # 获取页面文本内容
            try:
                text = await self.page.evaluate('() => document.body.innerText')
                
                # 检查关键状态
                if '转换完成' in text or 'conversion complete' in text.lower():
                    print("✅ 检测到转换完成！")
                    break
                elif '错误' in text or 'error' in text.lower():
                    print("⚠️ 检测到可能的错误")
                    break
                else:
                    print(f"  检查 {i+1}/10 - 转换进行中...")
                    
            except Exception as e:
                print(f"  检查失败: {e}")
                
    async def download_files(self):
        """下载生成的文件"""
        print("\n📥 准备下载文件...")
        
        # 查找下载链接或按钮
        try:
            # 等待下载按钮出现
            await self.page.wait_for_selector('text=下载', timeout=10000)
            print("✅ 找到下载按钮")
            
            # 点击下载
            await self.page.click('text=下载')
            print("✅ 已点击下载")
            
            await asyncio.sleep(10)
            
        except Exception as e:
            print(f"⚠️ 自动下载失败，请手动下载: {e}")
            
    async def close(self):
        """关闭浏览器"""
        if self.browser:
            print("\n🔒 关闭浏览器...")
            await self.browser.close()
            print("✅ 浏览器已关闭")
            
    async def run_full_automation(self, notebook_path):
        """运行完整的自动化流程"""
        try:
            await self.start()
            await self.open_colab()
            await self.upload_notebook(notebook_path)
            await self.run_all_cells()
            await self.monitor_progress()
            await self.download_files()
            
            print("\n🎉 自动化流程完成！")
            print("请检查下载的 GGUF 文件")
            
        except Exception as e:
            print(f"\n❌ 自动化失败: {e}")
        finally:
            # 保持浏览器打开一段时间，让用户查看结果
            print("\n⏳ 浏览器将保持打开 2 分钟...")
            await asyncio.sleep(120)
            await self.close()


async def main():
    """主函数"""
    print("="*70)
    print("Google Colab 智能自动化")
    print("="*70)
    
    notebook_path = "d:\\temp\\pojie\\convert_v3_colab.ipynb"
    
    automation = ColabAutomation()
    await automation.run_full_automation(notebook_path)


if __name__ == "__main__":
    asyncio.run(main())
