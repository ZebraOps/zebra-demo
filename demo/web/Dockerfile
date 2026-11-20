# 演示前端：nginx 托管 ZebraAdmin 的构建产物，并把 API 前缀全部转给网关。
# 只监听容器 80，宿主映射到 127.0.0.1:8080。
# 仅用于本地演示。
FROM nginx:1.27-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY dist /usr/share/nginx/html

EXPOSE 80
