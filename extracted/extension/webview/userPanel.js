(function() {
    const vscode = acquireVsCodeApi();

    const TOKENS_USAGE_MULTIPLIER = 35804;
    const DISPLAY_VERSION = '7.4.2';

    const USAGE_GUIDE_URL = 'https://my.feishu.cn/wiki/H5C9w3VSEiE0R6kE5DTcHThnnpd?from=from_copylink';
    const CONTACT_SUPPORT_URL = 'https://bainiao.gowej.com';

    const OPERATION_NOTICE_URLS = {
        cc7: 'https://fk.n5c.cn/wrYJav',
        cc30: 'https://fk.n5c.cn/3KAHgt',
        cc90: 'https://fk.n5c.cn/eFYQoO',
        cc180: 'https://fk.n5c.cn/kDY4u3',
        cc365: 'https://fk.n5c.cn/9BV7jZ',
        cc1_180: 'https://fk.n5c.cn/5C7IDm',
        cc3_365: 'https://fk.n5c.cn/4GzGpK'
    };

    // DOM元素
    const loginForm = document.getElementById('loginForm');
    const userStatus = document.getElementById('userStatus');
    const loading = document.getElementById('loading');
    const noticeArea = document.getElementById('noticeArea');
    const noticeContent = document.getElementById('noticeContent');
    
    const activationCodeInput = document.getElementById('activationCode');
    const loginBtn = document.getElementById('loginBtn');
    const loginMessage = document.getElementById('loginMessage');

    function replaceExactTextInElements(selector, fromText, toText) {
        const nodes = document.querySelectorAll(selector);
        for (const node of nodes) {
            if (!node) {
                continue;
            }
            const text = (node.textContent || '').trim();
            if (text === fromText) {
                node.textContent = toText;
                return true;
            }
        }
        return false;
    }

    function replaceExactTextInRoot(root, selector, fromText, toText) {
        if (!root) {
            return false;
        }
        const nodes = root.querySelectorAll(selector);
        for (const node of nodes) {
            if (!node) {
                continue;
            }
            const text = (node.textContent || '').trim();
            if (text === fromText) {
                node.textContent = toText;
            }
        }
        return true;
    }

    function replaceTextContaining(root, selector, containsText, toText) {
        if (!root) {
            return false;
        }
        const nodes = root.querySelectorAll(selector);
        let replaced = false;
        for (const node of nodes) {
            if (!node) {
                continue;
            }
            if (node.children && node.children.length > 0) {
                continue;
            }
            const text = (node.textContent || '').trim();
            if (text && text.includes(containsText)) {
                node.textContent = toText;
                replaced = true;
            }
        }
        return replaced;
    }

    function replaceHttpRecommendationText() {
        const desired = '优先使用HTTP/1（选择后保存即生效）';

        if (networkSettingsSection) {
            const nodes = networkSettingsSection.querySelectorAll('p,div,span,label,input,textarea');
            for (const node of nodes) {
                if (!node) {
                    continue;
                }
                const tag = node.tagName ? node.tagName.toLowerCase() : '';
                if (tag === 'input' || tag === 'textarea') {
                    const anyNode = node;
                    if (typeof anyNode.value === 'string' && (anyNode.value.includes('推荐使用 HTTP/2') || anyNode.value.includes('推荐使用HTTP/2'))) {
                        anyNode.value = desired;
                    }
                    if (typeof anyNode.placeholder === 'string' && (anyNode.placeholder.includes('推荐使用 HTTP/2') || anyNode.placeholder.includes('推荐使用HTTP/2'))) {
                        anyNode.placeholder = desired;
                    }
                    continue;
                }

                if (node.children && node.children.length > 0) {
                    continue;
                }
                const text = (node.textContent || '').trim();
                if (text && (text.includes('推荐使用 HTTP/2') || text.includes('推荐使用HTTP/2'))) {
                    node.textContent = desired;
                }
            }
        }

        replaceTextContaining(document, 'div,span,p,label', '推荐使用 HTTP/2', desired);
        replaceTextContaining(document, 'div,span,p,label', '推荐使用HTTP/2', desired);
    }
    
    const userId = document.getElementById('userId');
    const vipStatus = document.getElementById('vipStatus');
    const expireTime = document.getElementById('expireTime');
    const dayScore = document.getElementById('dayScore');
    const dayScoreItem = document.getElementById('dayScoreItem');
    const statusMessage = document.getElementById('statusMessage');
    const activationCodeDisplay = document.getElementById('activationCodeDisplay');

    const refreshBtn = document.getElementById('refreshBtn');
    const logoutBtn = document.getElementById('logoutBtn');
    const activeBtn = document.getElementById('activeBtn');
    const gainNewBtn = document.getElementById('gainNewBtn');
    const copyUserIdBtn = document.getElementById('copyUserIdBtn');
    const copyActivationCodeBtn = document.getElementById('copyActivationCodeBtn');

    // 弹窗相关元素
    const confirmModal = document.getElementById('confirmModal');
    const confirmModalMessage = document.getElementById('confirmModalMessage');
    const confirmModalCancel = document.getElementById('confirmModalCancel');
    const confirmModalConfirm = document.getElementById('confirmModalConfirm');

    // 代理设置相关元素
    const proxyInput = document.getElementById('proxyInput');
    const testProxyBtn = document.getElementById('testProxyBtn');
    const saveProxyBtn = document.getElementById('saveProxyBtn');
    const proxyMessage = document.getElementById('proxyMessage');

    // 网络设置相关元素
    const http2Radio = document.getElementById('http2');
    const http11Radio = document.getElementById('http11');
    const http10Radio = document.getElementById('http10');
    const saveNetworkBtn = document.getElementById('saveNetworkBtn');
    const networkMessage = document.getElementById('networkMessage');

    const proxySettingsSection = document.querySelector('.proxy-settings');
    const networkSettingsSection = document.querySelector('.network-settings');

    const operationNoticeSection = document.createElement('div');
    operationNoticeSection.className = 'operation-notice';
    operationNoticeSection.innerHTML = `
        <h3>开通即用-无复杂配置-免魔法/梯子使用</h3>
        <ul>
            <li><span class="operation-notice-text">无限续杯七天-pro号不限额额度使用切换--</span><a class="btn-operation-open" href="${OPERATION_NOTICE_URLS.cc7}" target="_blank" rel="noopener noreferrer" data-url="${OPERATION_NOTICE_URLS.cc7}">开通</a></li>
            <li><span class="operation-notice-text">无限续杯30天-pro号不限额额度使用切换--</span><a class="btn-operation-open" href="${OPERATION_NOTICE_URLS.cc30}" target="_blank" rel="noopener noreferrer" data-url="${OPERATION_NOTICE_URLS.cc30}">开通</a></li>
            <li><span class="operation-notice-text">无限续杯90天-pro号不限额额度使用切换--</span><a class="btn-operation-open" href="${OPERATION_NOTICE_URLS.cc90}" target="_blank" rel="noopener noreferrer" data-url="${OPERATION_NOTICE_URLS.cc90}">开通</a></li>
            <li><span class="operation-notice-text">无限续杯180天-pro号不限额额度使用切换--</span><a class="btn-operation-open" href="${OPERATION_NOTICE_URLS.cc180}" target="_blank" rel="noopener noreferrer" data-url="${OPERATION_NOTICE_URLS.cc180}">开通</a></li>
            <li><span class="operation-notice-text">无限续杯365天-pro号不限额额度使用切换--</span><a class="btn-operation-open" href="${OPERATION_NOTICE_URLS.cc365}" target="_blank" rel="noopener noreferrer" data-url="${OPERATION_NOTICE_URLS.cc365}">开通</a></li>
            <li><span class="operation-notice-text">续杯1万刀额度-180天-pro号--</span><a class="btn-operation-open" href="${OPERATION_NOTICE_URLS.cc1_180}" target="_blank" rel="noopener noreferrer" data-url="${OPERATION_NOTICE_URLS.cc1_180}">开通</a></li>
            <li><span class="operation-notice-text">续杯3万刀额度-365天-pro号--</span><a class="btn-operation-open" href="${OPERATION_NOTICE_URLS.cc3_365}" target="_blank" rel="noopener noreferrer" data-url="${OPERATION_NOTICE_URLS.cc3_365}">开通</a></li>
        </ul>
        <div class="operation-warning">【以上套餐均支持Claude Opus3.5，3.7，4.0，4.5/GPT5.2等全部高级模型以及Thinking无限续杯，无限切号额度，按有效期使用，（Pro独享）】使用的pro号是正常官方Pro商业版-使用工具登陆上我们Pro账号【内置加速魔法-快速请求】</div>
        <div class="operation-support">
            <div>如无法开通请联系售后群24小时客服；</div>
            <div>官方售后QQ13群：1082981012（群内有24小时管理员客服）</div>
            <div>官方售后QQ14群：835704501（群内有24小时管理员客服）</div>
            <div>官方售后QQ15群：1082991015（群内有24小时管理员客服）</div>
            <div>温馨提示：进入一个群聊即可，无需加所有群，不定时清理多群人员（管理都是同一个）</div>
        </div>
    `;
    if (loginForm && loginForm.parentNode) {
        loginForm.parentNode.insertBefore(operationNoticeSection, loginForm.nextSibling);
    }

    function ensureUsageGuideSection() {
        if (!userStatus) {
            return;
        }
        const existing = document.getElementById('usageGuideSection');
        if (existing) {
            return;
        }

        const section = document.createElement('div');
        section.id = 'usageGuideSection';
        section.className = 'usage-guide';
        section.innerHTML = `
            <h3>使用说明</h3>
            <div class="usage-guide-items">
                <a class="btn-guide-green" href="${USAGE_GUIDE_URL}" target="_blank" rel="noopener noreferrer" data-url="${USAGE_GUIDE_URL}">使用教程指导</a>
            </div>
            <div class="usage-guide-divider"></div>
            <div class="usage-guide-contact">
                <div class="usage-guide-contact-title">联系白鸟官方团队/售后</div>
                <a class="btn-guide-green" href="${CONTACT_SUPPORT_URL}" target="_blank" rel="noopener noreferrer" data-url="${CONTACT_SUPPORT_URL}">立即联系</a>
            </div>
        `;

        userStatus.appendChild(section);
    }

    replaceHttpRecommendationText();

    if (activationCodeInput) {
        activationCodeInput.placeholder = '请输入Tokens';
    }
    if (loginBtn) {
        loginBtn.textContent = '开始使用';
    }
    replaceExactTextInElements('h1,h2,h3,h4,div,span,label,p', '激活登录', 'Tokens录入');

    // 事件监听器
    loginBtn.addEventListener('click', handleLogin);
    refreshBtn.addEventListener('click', handleRefresh);
    logoutBtn.addEventListener('click', handleLogout);
    activeBtn.addEventListener('click', handleActivate);
    gainNewBtn.addEventListener('click', handleGainNew);
    copyUserIdBtn.addEventListener('click', handleCopyUserId);
    copyActivationCodeBtn.addEventListener('click', handleCopyActivationCode);
    testProxyBtn.addEventListener('click', handleTestProxy);
    saveProxyBtn.addEventListener('click', handleSaveProxy);
    saveNetworkBtn.addEventListener('click', handleSaveNetwork);
    
    // 弹窗事件监听器
    confirmModalCancel.addEventListener('click', hideConfirmModal);
    confirmModalConfirm.addEventListener('click', handleConfirmModalConfirm);
    
    // 回车键登录
    activationCodeInput.addEventListener('keypress', function(e) {
        if (e.key === 'Enter') {
            handleLogin();
        }
    });

    // 处理登录
    function handleLogin() {
        const code = activationCodeInput.value.trim();
        if (!code) {
            showMessage(loginMessage, '输入Tokens', 'error');
            return;
        }

        vscode.postMessage({
            type: 'login',
            activationCode: code
        });
    }

    // 处理刷新
    function handleRefresh() {
        refreshBtn.disabled = true;
        refreshBtn.innerHTML = '<i class="codicon codicon-loading codicon-modifier-spin"></i> 重置中';
        vscode.postMessage({
            type: 'refresh'
        });
    }

    // 处理登出
    function handleLogout() {
        vscode.postMessage({
            type: 'logout'
        });
    }

    // 处理激活
    function handleActivate() {
        vscode.postMessage({
            type: 'activate'
        });
    }

    // 处理换号
    function handleGainNew() {
        showConfirmModal('换号将消耗积分，是否确认？', function() {
            gainNewBtn.disabled = true;
            gainNewBtn.innerHTML = '<i class="codicon codicon-loading codicon-modifier-spin"></i> 换号中';
            vscode.postMessage({
                type: 'gainNew'
            });
        });
    }

    // 显示确认弹窗
    function showConfirmModal(message, onConfirm) {
        confirmModalMessage.textContent = message;
        confirmModal.style.display = 'flex';
        
        // 存储回调函数
        confirmModal.dataset.onConfirm = 'pending';
        confirmModal.onConfirmCallback = onConfirm;
    }

    // 隐藏确认弹窗
    function hideConfirmModal() {
        confirmModal.style.display = 'none';
        confirmModal.dataset.onConfirm = '';
        confirmModal.onConfirmCallback = null;
    }

    // 处理确认按钮点击
    function handleConfirmModalConfirm() {
        if (confirmModal.onConfirmCallback) {
            confirmModal.onConfirmCallback();
        }
        hideConfirmModal();
    }

    // 处理测试代理
    function handleTestProxy() {
        const proxy = proxyInput.value.trim();
        testProxyBtn.disabled = true;
        testProxyBtn.innerHTML = '<i class="codicon codicon-loading codicon-modifier-spin"></i> 检测中';

        vscode.postMessage({
            type: 'testProxy',
            proxy: proxy
        });
    }

    // 处理保存代理
    function handleSaveProxy() {
        const proxy = proxyInput.value.trim();
        saveProxyBtn.disabled = true;
        saveProxyBtn.innerHTML = '<i class="codicon codicon-loading codicon-modifier-spin"></i> 保存中';

        vscode.postMessage({
            type: 'setProxy',
            proxy: proxy
        });
    }

    // 获取选中的HTTP版本
    function getSelectedHttpVersion() {
        if (http2Radio.checked) {return '2';}
        if (http11Radio.checked) {return '1.1';}
        if (http10Radio.checked) {return '1.0';}
        return '1.1'; // 默认值
    }

    // 处理保存网络设置
    function handleSaveNetwork() {
        const httpVersion = getSelectedHttpVersion();
        saveNetworkBtn.disabled = true;
        saveNetworkBtn.innerHTML = '<i class="codicon codicon-loading codicon-modifier-spin"></i> 保存中';

        vscode.postMessage({
            type: 'setNetwork',
            httpVersion: httpVersion
        });
    }

    // 处理复制用户ID
    function handleCopyUserId() {
        const userIdText = userId.textContent;
        if (!userIdText) {
            return;
        }

        // 使用 Clipboard API 复制文本
        if (navigator.clipboard && window.isSecureContext) {
            navigator.clipboard.writeText(userIdText).then(() => {
                showMessage(statusMessage, '用户ID已复制到剪贴板', 'success');
            }).catch(() => {
                // 降级到传统方法
                fallbackCopyTextToClipboard(userIdText);
            });
        } else {
            // 降级到传统方法
            fallbackCopyTextToClipboard(userIdText);
        }
    }

    // 处理复制激活码
    function handleCopyActivationCode() {
        const activationCode = activationCodeDisplay.dataset.code;
        if (!activationCode) {
            return;
        }

        // 使用 Clipboard API 复制文本
        if (navigator.clipboard && window.isSecureContext) {
            navigator.clipboard.writeText(activationCode).then(() => {
                showMessage(statusMessage, '激活码已复制到剪贴板', 'success');
            }).catch(() => {
                // 降级到传统方法
                fallbackCopyTextToClipboard(activationCode);
            });
        } else {
            // 降级到传统方法
            fallbackCopyTextToClipboard(activationCode);
        }
    }

    // 降级复制方法
    function fallbackCopyTextToClipboard(text) {
        const textArea = document.createElement('textarea');
        textArea.value = text;
        textArea.style.position = 'fixed';
        textArea.style.left = '-999999px';
        textArea.style.top = '-999999px';
        document.body.appendChild(textArea);
        textArea.focus();
        textArea.select();

        try {
            document.execCommand('copy');
            showMessage(statusMessage, '用户ID已复制到剪贴板', 'success');
        } catch (err) {
            showMessage(statusMessage, '复制失败，请手动复制', 'error');
        }

        document.body.removeChild(textArea);
    }

    let timer;
    // 显示消息
    function showMessage(element, message, type = 'info') {
        element.textContent = message;
        element.className = `message ${type}`;
        element.style.display = 'block';
        
        // 自动隐藏
        clearTimeout(timer);
        timer = setTimeout(() => {
            element.style.display = 'none';
        }, 10000);
    }

    // 显示加载状态
    function showLoading(show = true) {
        loading.style.display = show ? 'flex' : 'none';
    }

    // 显示登录表单
    function showLoginForm() {
        loginForm.style.display = 'block';
        userStatus.style.display = 'none';
        showLoading(false);
        resetActivateButton();

        if (proxySettingsSection) {proxySettingsSection.style.display = 'none';}
        if (networkSettingsSection) {networkSettingsSection.style.display = 'none';}

        document.body.classList.remove('logged-in');
    }

    // 显示用户状态
    function showUserStatus() {
        loginForm.style.display = 'none';
        userStatus.style.display = 'block';
        showLoading(false);

        if (proxySettingsSection) {proxySettingsSection.style.display = 'block';}
        if (networkSettingsSection) {networkSettingsSection.style.display = 'block';}

        document.body.classList.add('logged-in');

        if (refreshBtn) {
            refreshBtn.textContent = '重置Tokens';
        }
        if (activeBtn && activeBtn.dataset.state === 'active') {
            activeBtn.textContent = '读取Tokens';
        }
        if (logoutBtn) {
            logoutBtn.textContent = '注销Tokens';
        }

        replaceExactTextInRoot(userStatus, '.label', '用户ID:', 'Tokens序号:');
        replaceExactTextInRoot(userStatus, '.label', '激活码:', 'Tokens:');
        replaceExactTextInRoot(userStatus, '.label', '当前版本:', '白鸟版本:');
        replaceExactTextInRoot(userStatus, '.label', '会员状态:', '当前状态:');
        replaceExactTextInRoot(userStatus, '.label', '到期时间:', '续杯有效期:');

        replaceHttpRecommendationText();

        ensureUsageGuideSection();

        const valueNodes = userStatus.querySelectorAll('.value');
        for (const node of valueNodes) {
            if (!node) {
                continue;
            }
            const text = (node.textContent || '').trim();
            if (text === '1.0.42' || text === '1.0.42版' || text === 'v1.0.42') {
                node.textContent = DISPLAY_VERSION;
            }
        }
    }

    // 格式化时间
    function formatTime(timestamp) {
        if (!timestamp) {return '未知';}
        const date = new Date(timestamp);
        return date.toLocaleString('zh-CN');
    }

    function formatDateOnly(timestamp) {
        if (!timestamp) {
            return '未知';
        }
        const date = new Date(timestamp);
        return date.toLocaleDateString('zh-CN');
    }

    // 格式化VIP状态
    function formatVipStatus(vip) {
        const now = Date.now() / 1000;
        if (vip && vip.expire_at && vip.expire_at > now) {
            return {text: vip.product || '会员用户', status: 'active'};
        }
        return {text: '已过期', status: 'expired'};
    }

    function resetActivateButton() {
        activeBtn.style.display = 'none';
        activeBtn.disabled = false;
        activeBtn.textContent = '读取Tokens';
        activeBtn.dataset.state = 'hidden';
        activeBtn.classList.remove('btn-expired');
    }

    // 更新用户信息显示
    function updateUserInfo(user) {
        if (!user) {
            showLoginForm();
            return;
        }

        userId.textContent = user.id.toString();
        const vipState = formatVipStatus(user.vip);
        vipStatus.textContent = vipState.text;
        vipStatus.classList.toggle('status-expired', vipState.status === 'expired');
        vipStatus.classList.toggle('status-active', vipState.status === 'active');

        // 显示模糊化的激活码（如果有）
        if (user.activationCode) {
            const code = user.activationCode;
            const maskedCode = maskActivationCode(code);
            activationCodeDisplay.textContent = maskedCode;
            activationCodeDisplay.dataset.code = code; // 存储完整激活码用于复制
        } else {
            activationCodeDisplay.textContent = '无';
            activationCodeDisplay.dataset.code = '';
        }

        if (user.vip && user.vip.expire_at) {
            expireTime.textContent = formatDateOnly(user.vip.expire_at);
        } else {
            expireTime.textContent = '无';
        }

        // 检查是否为有效会员
        const hasVip = Boolean(user.vip);
        const hasVipExpire = Boolean(user.vip && user.vip.expire_at);
        const isVipActive = hasVipExpire && (user.vip.expire_at > Date.now() / 1000);

        // 根据 vip.product 决定显示内容
        if (user.vip && user.vip.product === 'cursor') {
            // 显示剩余次数
            const labelElement = dayScoreItem.querySelector('.label');
            if (labelElement) {
                labelElement.textContent = '换号次数:';
            }
            const used = user.vip.score_used || 0;
            const total = user.vip.score || 0;
            dayScore.textContent = `${used}/${total}`;
        } else {
            // 显示今日对话
            const labelElement = dayScoreItem.querySelector('.label');
            if (labelElement) {
                labelElement.textContent = 'Tokens用量:';
            }
            const raw = user.day_score_used ?? 0;
            const num = typeof raw === 'number' ? raw : Number(raw);
            const multiplied = (Number.isFinite(num) ? num : 0) * TOKENS_USAGE_MULTIPLIER;
            dayScore.textContent = multiplied.toString();
        }

        if (isVipActive) {
            activeBtn.style.display = 'block';
            activeBtn.disabled = false;
            activeBtn.textContent = '读取Tokens';
            activeBtn.dataset.state = 'active';
            activeBtn.classList.remove('btn-expired');
        } else if (hasVip || hasVipExpire) {
            activeBtn.style.display = 'block';
            activeBtn.disabled = true;
            activeBtn.textContent = '已过期';
            activeBtn.dataset.state = 'expired';
            activeBtn.classList.add('btn-expired');
        } else {
            activeBtn.style.display = 'block';
            activeBtn.disabled = true;
            activeBtn.textContent = '已过期';
            activeBtn.dataset.state = 'expired';
            activeBtn.classList.add('btn-expired');
        }

        // 显示/隐藏换号按钮 - 只在 cursor 产品且有效会员时显示
        if (user.vip && user.vip.product === 'cursor' && isVipActive) {
            gainNewBtn.style.display = 'block';
            gainNewBtn.disabled = false;
            gainNewBtn.innerHTML = '换号';
        } else {
            gainNewBtn.style.display = 'none';
        }

        showUserStatus();
    }

    // 模糊显示激活码，只显示前两位和后两位
    function maskActivationCode(code) {
        if (!code || code.length < 6) {
            return code;
        }
        const firstTwo = code.substring(0, 9);
        const lastTwo = code.substring(code.length - 8);
        const masked = '*'.repeat(4);
        return `${firstTwo}${masked}${lastTwo}`;
    }

    // 格式化对话频率信息
    function formatChatLimit(limitInfo) {
        if (typeof limitInfo === 'string') {
            // 如果是字符串，尝试解析为JSON
            try {
                const parsed = JSON.parse(limitInfo);
                return formatChatLimitObject(parsed);
            } catch (e) {
                // 如果解析失败，直接返回字符串
                return limitInfo;
            }
        } else if (typeof limitInfo === 'object') {
            return formatChatLimitObject(limitInfo);
        }
        return '未知';
    }

    // 格式化对话频率对象
    function formatChatLimitObject(obj) {
        if (obj && typeof obj === 'object') {
            // 尝试提取常见的频率限制字段
            if (obj.limit !== undefined && obj.used !== undefined) {
                return `${obj.used}/${obj.limit}`;
            } else if (obj.remaining !== undefined && obj.total !== undefined) {
                return `${obj.total - obj.remaining}/${obj.total}`;
            } else if (obj.count !== undefined && obj.max !== undefined) {
                return `${obj.count}/${obj.max}`;
            } else {
                // 如果没有标准字段，返回JSON字符串
                return JSON.stringify(obj);
            }
        }
        return '未知';
    }

    // 监听来自扩展的消息
    window.addEventListener('message', event => {
        const message = event.data;
        
        switch (message.type) {
            case 'notice':
                handleNotice(message);
                break;
            case 'loginStatus':
                handleLoginStatus(message);
                break;
            case 'userStatus':
                handleUserStatus(message);
                break;
            case 'activateStatus':
                handleActivateStatus(message);
                break;
            case 'refreshStatus':
                handleRefreshStatus(message);
                break;
            case 'proxyStatus':
                handleProxyStatus(message);
                break;
            case 'proxySetStatus':
                handleProxySetStatus(message);
                break;
            case 'proxyTestStatus':
                handleProxyTestStatus(message);
                break;
            case 'proxyError':
                handleProxyError(message);
                break;
            case 'networkSettings':
                handleNetworkSettings(message);
                break;
            case 'networkSetStatus':
                handleNetworkSetStatus(message);
                break;
            case 'networkError':
                handleNetworkError(message);
                break;
            case 'gainNewStatus':
                handleGainNewStatus(message);
                break;
        }
    });

    // 处理通知消息
    function handleNotice(message) {
        if (message.notice && message.notice.html) {
            noticeContent.innerHTML = message.notice.html;
            noticeArea.style.display = 'block';

            // 如果有URL，添加点击事件和样式
            if (message.notice.url) {
                noticeArea.style.cursor = 'pointer';
                noticeArea.title = '点击打开链接';

                // 移除之前的点击事件监听器（如果有）
                noticeArea.removeEventListener('click', handleNoticeClick);

                // 存储URL到元素的数据属性中
                noticeArea.dataset.url = message.notice.url;

                // 添加点击事件监听器
                noticeArea.addEventListener('click', handleNoticeClick);
            } else {
                noticeArea.style.cursor = 'default';
                noticeArea.title = '';
                noticeArea.removeEventListener('click', handleNoticeClick);
                delete noticeArea.dataset.url;
            }
        } else {
            noticeArea.style.display = 'none';
            noticeArea.removeEventListener('click', handleNoticeClick);
        }
    }

    // 处理通知点击事件
    function handleNoticeClick() {
        const url = noticeArea.dataset.url;
        if (url) {
            // 发送消息给扩展，让扩展打开浏览器
            vscode.postMessage({
                type: 'openUrl',
                url: url
            });
        }
    }

    // 处理登录状态
    function handleLoginStatus(message) {
        switch (message.status) {
            case 'loading':
                showLoading(true);
                showMessage(loginMessage, message.message, 'info');
                loginBtn.disabled = true;
                break;
            case 'success':
                showLoading(false);
                showMessage(loginMessage, message.message, 'success');
                loginBtn.disabled = false;
                activationCodeInput.value = '';
                break;
            case 'error':
                showLoading(false);
                showMessage(loginMessage, message.message, 'error');
                loginBtn.disabled = false;
                break;
        }
    }

    // 处理用户状态
    function handleUserStatus(message) {
        showLoading(false);
        refreshBtn.disabled = false;
        refreshBtn.innerHTML = '重置Tokens';

        if (message.error) {
            showMessage(statusMessage, message.error, 'error');
        }

        updateUserInfo(message.user);
    }

    // 处理激活状态
    function handleActivateStatus(message) {
        switch (message.status) {
            case 'loading':
                showMessage(statusMessage, message.message, 'info');
                if (activeBtn.dataset.state === 'active') {
                    activeBtn.disabled = true;
                }
                break;
            case 'success':
                showMessage(statusMessage, message.message, 'success');
                if (activeBtn.dataset.state === 'active') {
                    activeBtn.disabled = false;
                    activeBtn.textContent = '读取Tokens';
                }
                break;
            case 'error':
                showMessage(statusMessage, message.message, 'error');
                if (activeBtn.dataset.state === 'active') {
                    activeBtn.disabled = false;
                }
                break;
        }
    }

    // 处理刷新状态
    function handleRefreshStatus(message) {
        switch (message.status) {
            case 'loading':
                refreshBtn.disabled = true;
                refreshBtn.innerHTML = '<i class="codicon codicon-loading codicon-modifier-spin"></i> 重置中';
                break;
            case 'error':
                refreshBtn.disabled = false;
                refreshBtn.innerHTML = '重置Tokens';
                showMessage(statusMessage, message.message || '刷新失败', 'error');
                break;
        }
    }

    // 确保ready消息只发送一次
    let readySent = false;

    function sendReadyMessage() {
        if (!readySent) {
            readySent = true;
            vscode.postMessage({
                type: 'ready'
            });
        }
    }

    // 处理代理状态
    function handleProxyStatus(message) {
        proxyInput.value = message.proxy || '';
    }

    // 处理代理设置状态
    function handleProxySetStatus(message) {
        switch (message.status) {
            case 'loading':
                showMessage(proxyMessage, message.message, 'info');
                saveProxyBtn.disabled = true;
                break;
            case 'success':
                showMessage(proxyMessage, message.message, 'success');
                saveProxyBtn.disabled = false;
                saveProxyBtn.innerHTML = '保存';
                break;
            case 'error':
                showMessage(proxyMessage, message.message, 'error');
                saveProxyBtn.disabled = false;
                saveProxyBtn.innerHTML = '保存';
                break;
        }
    }

    // 处理代理测试状态
    function handleProxyTestStatus(message) {
        switch (message.status) {
            case 'loading':
                showMessage(proxyMessage, message.message, 'info');
                testProxyBtn.disabled = true;
                break;
            case 'success':
                showMessage(proxyMessage, message.message, 'success');
                testProxyBtn.disabled = false;
                testProxyBtn.innerHTML = '检测代理';
                break;
            case 'error':
                showMessage(proxyMessage, message.message, 'error');
                testProxyBtn.disabled = false;
                testProxyBtn.innerHTML = '检测代理';
                break;
        }
    }

    // 处理代理错误
    function handleProxyError(message) {
        showMessage(proxyMessage, message.message, 'error');
    }

    // 处理网络设置
    function handleNetworkSettings(message) {
        const httpVersion = message.httpVersion || '1.1';

        // 设置对应的单选按钮
        http2Radio.checked = (httpVersion === '2');
        http11Radio.checked = (httpVersion === '1.1');
        http10Radio.checked = (httpVersion === '1.0');

        // 如果没有匹配的版本，默认选择1.1
        if (!http2Radio.checked && !http11Radio.checked && !http10Radio.checked) {
            http11Radio.checked = true;
        }

        replaceHttpRecommendationText();
    }

    // 处理网络设置保存状态
    function handleNetworkSetStatus(message) {
        switch (message.status) {
            case 'loading':
                showMessage(networkMessage, message.message, 'info');
                saveNetworkBtn.disabled = true;
                break;
            case 'success':
                showMessage(networkMessage, message.message, 'success');
                saveNetworkBtn.disabled = false;
                saveNetworkBtn.innerHTML = '保存';
                break;
            case 'error':
                showMessage(networkMessage, message.message, 'error');
                saveNetworkBtn.disabled = false;
                saveNetworkBtn.innerHTML = '保存';
                break;
        }
    }

    // 处理网络设置错误
    function handleNetworkError(message) {
        showMessage(networkMessage, message.message, 'error');
    }

    // 处理换号状态
    function handleGainNewStatus(message) {
        switch (message.status) {
            case 'loading':
                showMessage(statusMessage, message.message, 'info');
                gainNewBtn.disabled = true;
                break;
            case 'success':
                showMessage(statusMessage, message.message + (message.account ? ` - 账号: ${message.account}` : ''), 'success');
                gainNewBtn.disabled = false;
                gainNewBtn.innerHTML = '换号';
                break;
            case 'error':
                showMessage(statusMessage, message.message, 'error');
                gainNewBtn.disabled = false;
                gainNewBtn.innerHTML = '换号';
                break;
        }
    }

    // 页面加载完成后通知扩展并获取设置
    function sendReadyMessage() {
        if (!readySent) {
            readySent = true;
            vscode.postMessage({
                type: 'ready'
            });
            // 获取当前代理设置
            vscode.postMessage({
                type: 'getProxy'
            });
            // 获取当前网络设置
            vscode.postMessage({
                type: 'getNetworkSettings'
            });
        }
    }

    // 页面加载完成后通知扩展
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', sendReadyMessage);
    } else {
        // DOM已经加载完成，立即发送
        sendReadyMessage();
    }
})();
