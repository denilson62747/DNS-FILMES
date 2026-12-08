import {
  handleCinemaProxyRequest,
  type ProxyRequest,
  type ProxyResponse,
} from '../web/server/cinemaProxy.js';

export default async function handler(req: ProxyRequest, res: ProxyResponse) {
  await handleCinemaProxyRequest(req, res);
}
