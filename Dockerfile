# 第一个阶段：构建阶段
FROM swr.cn-north-4.myhuaweicloud.com/ddn-k8s/docker.io/node:18-alpine as build-stage

WORKDIR /app

# 先复制依赖文件利用缓存
COPY package.json package-lock.json* ./

# 设置国内源并安装依赖
RUN npm config set registry https://registry.npmmirror.com && \
    npm install --force && \
    chmod -R +x node_modules/.bin/ && \
    npm cache clean --force

# 复制源代码并构建
COPY . .
RUN chmod +x node_modules/.bin/vue-cli-service && \
    npm run build


# 第二个阶段：运行阶段
FROM swr.cn-north-4.myhuaweicloud.com/ddn-k8s/docker.io/nginx:1.22.1-alpine as server-stage

# 解决Nginx权限问题：提前创建缓存目录并授权
RUN mkdir -p /var/cache/nginx/client_temp && \
    chown -R nginx:nginx /var/cache/nginx && \
    chmod -R 755 /var/cache/nginx

# 复制自定义nginx配置（如果配置中有user指令，建议移除）
COPY ./nginx.conf /etc/nginx/conf.d/default.conf

# 复制构建产物并设置权限
COPY --from=build-stage --chown=nginx:nginx /app/dist /usr/share/nginx/html

# 暴露端口
EXPOSE 80

# 使用非root用户运行
USER nginx

CMD ["nginx", "-g", "daemon off;"]