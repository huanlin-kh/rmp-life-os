/** @type {import('next').NextConfig} */
const nextConfig = {
  devIndicators: false,
  output: 'export', // 告诉 Next.js：我要导出静态网页文件，这样手机才能运行
  images: {
    unoptimized: true, // 告诉 Next.js：不要优化图片，否则手机端插画显示不出来
  },
};

export default nextConfig;
