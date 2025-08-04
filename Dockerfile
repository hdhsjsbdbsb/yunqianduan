# 第一个阶段：构建阶段
FROM swr.cn-north-4.myhuaweicloud.com/ddn-k8s/docker.io/node:18-alpine AS build-stage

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
FROM swr.cn-north-4.myhuaweicloud.com/ddn-k8s/docker.io/nginx:1.22.1-alpine AS server-stage

# 复制自定义nginx配置（可保留user指令，root用户下会生效）
COPY ./nginx.conf /etc/nginx/conf.d/default.conf

# 复制构建产物（无需特殊权限设置，root用户默认有权限）
COPY --from=build-stage /app/dist /usr/share/nginx/html

# 暴露端口
EXPOSE 80

# 不指定USER，默认使用root用户运行
CMD ["nginx", "-g", "daemon off;"]
    