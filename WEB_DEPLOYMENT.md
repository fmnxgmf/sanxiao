# Web 打包与 nginx 部署说明

## 1. 当前 Web 导出配置

项目已有 Godot Web 导出预设：`export_presets.cfg`。

当前预设名称：

```text
Web
```

当前关键配置：

- `platform="Web"`
- `export_filter="all_resources"`
- `variant/thread_support=false`
- `progressive_web_app/enabled=false`

说明：当前没有开启 Web 多线程，因此 nginx 一般不强制需要 `COOP/COEP` 跨源隔离头。如果以后开启 `thread_support=true`，需要补充对应响应头。

## 2. 安装/确认 Web Export Templates

Godot Web 导出需要安装对应版本 Export Templates。

在 Godot 编辑器中：

1. 打开 Godot。
2. 点击 `Editor`。
3. 点击 `Manage Export Templates...`。
4. 安装当前 Godot 版本对应的模板。

当前本机验证使用的 Godot 路径：

```powershell
D:\Godot_v4.6-stable_win64\Godot_v4.6-stable_win64.exe
```

## 3. 本地打包 Web

在项目根目录执行：

```powershell
New-Item -ItemType Directory -Path "D:\ai_code\sanxiao\dist\web" -Force | Out-Null
& "D:\Godot_v4.6-stable_win64\Godot_v4.6-stable_win64.exe" --headless --path "D:\ai_code\sanxiao" --export-release "Web" "D:\ai_code\sanxiao\dist\web\index.html"
```

导出成功后，目录大致包含：

```text
dist/web/index.html
dist/web/index.js
dist/web/index.wasm
dist/web/index.pck
```

具体文件名以 Godot 实际导出为准。

## 4. 本地简单预览

可以先用一个静态服务器预览：

```powershell
cd "D:\ai_code\sanxiao\dist\web"
python -m http.server 8080
```

浏览器访问：

```text
http://127.0.0.1:8080
```

注意：直接双击 `index.html` 通常不可靠，WebAssembly 和资源加载需要通过 HTTP 服务访问。

## 5. nginx 部署目录

服务器上建议部署到：

```text
/var/www/sanxiao
```

上传文件示例：

```bash
sudo mkdir -p /var/www/sanxiao
sudo chown -R $USER:$USER /var/www/sanxiao
rsync -av --delete ./dist/web/ user@your-server:/var/www/sanxiao/
```

如果在 Windows 本机上传，也可以用 `scp`：

```powershell
scp -r "D:\ai_code\sanxiao\dist\web\*" user@your-server:/var/www/sanxiao/
```

## 6. nginx 配置

创建配置文件：

```bash
sudo nano /etc/nginx/sites-available/sanxiao.conf
```

推荐配置：

```nginx
server {
    listen 80;
    server_name your-domain.com;

    root /var/www/sanxiao;
    index index.html;

    types {
        application/wasm wasm;
        application/javascript js;
        text/html html;
        application/octet-stream pck;
    }

    location / {
        try_files $uri $uri/ /index.html;
    }

    location ~* \.(wasm|pck|js|html)$ {
        add_header Cache-Control "public, max-age=3600";
        try_files $uri =404;
    }

    gzip on;
    gzip_types
        text/plain
        text/css
        application/javascript
        application/json
        application/wasm
        application/octet-stream;
}
```

启用站点：

```bash
sudo ln -s /etc/nginx/sites-available/sanxiao.conf /etc/nginx/sites-enabled/sanxiao.conf
sudo nginx -t
sudo systemctl reload nginx
```

访问：

```text
http://your-domain.com
```

## 7. HTTPS

正式上线建议使用 HTTPS。

如果服务器使用 Ubuntu/Debian，可以用 Certbot：

```bash
sudo apt update
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d your-domain.com
```

## 8. 如果以后开启 Web 多线程

如果后续把 Godot Web 导出预设改为：

```text
variant/thread_support=true
```

需要在 nginx `server` 内加：

```nginx
add_header Cross-Origin-Opener-Policy "same-origin" always;
add_header Cross-Origin-Embedder-Policy "require-corp" always;
```

否则浏览器可能无法启用 `SharedArrayBuffer`，导致多线程 Web 包运行失败。

## 9. 每次更新部署流程

1. 在本机重新导出 Web。
2. 上传 `dist/web/` 到服务器目录。
3. 执行 `sudo nginx -t`。
4. 执行 `sudo systemctl reload nginx`。
5. 浏览器强刷或清缓存检查新版本。

## 10. 常见问题

### 页面空白

- 确认不是直接双击打开 `index.html`。
- 打开浏览器控制台看 `.wasm` 或 `.pck` 是否 404。
- 确认 nginx root 指向的是导出的 `dist/web` 内容。

### wasm MIME 错误

确认 nginx 配置中包含：

```nginx
types {
    application/wasm wasm;
}
```

### 更新后浏览器还是旧版本

- 清理浏览器缓存。
- 临时把 `Cache-Control` 改短。
- 给导出目录全量覆盖上传。

### 手机浏览器看起来比例不对

当前项目已设置竖屏视口 `540x960`，如果需要进一步适配，可继续检查：

- `project.godot` 中 `display/window/size/viewport_width`
- `project.godot` 中 `display/window/size/viewport_height`
- `window/stretch/mode`
- `window/stretch/aspect`
