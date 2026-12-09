interface VpcServiceFetcher {
  fetch(input: RequestInfo | URL, init?: RequestInit): Promise<Response>;
}

interface GatewayEnv {
  VPS_ORIGIN: VpcServiceFetcher;
}

export default {
  async fetch(request: Request, env: GatewayEnv): Promise<Response> {
    const incomingUrl = new URL(request.url);
    const upstreamUrl = new URL(
      `${incomingUrl.pathname}${incomingUrl.search}`,
      'http://ios-pwa:8080'
    );

    const headers = new Headers(request.headers);
    headers.set('X-Forwarded-Host', incomingUrl.host);
    headers.set('X-Forwarded-Proto', 'https');
    const clientIp = request.headers.get('CF-Connecting-IP');
    if (clientIp) {
      headers.set('X-Real-IP', clientIp);
    }

    const upstreamRequest = new Request(upstreamUrl.toString(), request);
    for (const [k, v] of headers.entries()) {
      upstreamRequest.headers.set(k, v);
    }

    try {
      return await env.VPS_ORIGIN.fetch(upstreamRequest);
    } catch (err) {
      console.error(
        JSON.stringify({
          level: 'error',
          event: 'vps_origin_unreachable',
          path: incomingUrl.pathname,
          message: err instanceof Error ? err.message : String(err),
        })
      );
      return new Response(
        JSON.stringify({
          success: false,
          error: {
            code: 'ORIGIN_STARTING',
            message: 'Máy chủ MindClock đang khởi động lại. Bạn đợi vài giây rồi tải lại trang nhé.',
          },
        }),
        {
          status: 502,
          headers: { 'Content-Type': 'application/json; charset=utf-8' },
        }
      );
    }
  },
};
