# 第一个阶段：构建阶段，使用 Node.js 18 的 Alpine 镜像作为基础镜像
FROM swr.cn-north-4.myhuaweicloud.com/ddn-k8s/docker.io/node:18-alpine as build-stage

# 设置工作目录为 /app
WORKDIR /app

# 先复制依赖文件单独处理，利用Docker缓存机制
COPY package.json package-lock.json* ./

# 设置 npm registry 地址为国内源
RUN npm config set registry https://registry.npmmirror.com

# 安装依赖并修复权限问题
RUN npm install --force && \
    # 确保node_modules下的二进制文件有执行权限
    chmod -R +x node_modules/.bin/ && \
    # 清理npm缓存减小镜像体积
    npm cache clean --force

# 复制项目源代码（此时依赖已缓存，仅代码变更时会重新构建）
COPY . .

# 运行构建命令（添加权限保障）
RUN chmod +x node_modules/.bin/vue-cli-service && \
    npm run build


# 第二个阶段：运行 Nginx 提供 web 服务
FROM swr.cn-north-4.myhuaweicloud.com/ddn-k8s/docker.io/nginx:1.22.1-alpine as server-stage

# 复制自定义nginx配置
COPY ./nginx.conf /etc/nginx/conf.d/default.conf

# 从构建阶段复制构建结果，并设置正确权限
COPY --from=build-stage --chown=nginx:nginx /app/dist /usr/share/nginx/html

# 暴露端口
EXPOSE 80

# 使用非root用户运行nginx增强安全性
USER nginx

CMD ["nginx", "-g", "daemon off;"]
    