import fs from 'node:fs';
import path from 'node:path';
import express, { type Request, type Response } from 'express';
import createCheckoutHandler from './api/safepay/create-checkout.ts';
import safepayWebhookHandler from './api/safepay/webhook.ts';

const PORT = Number(process.env.PORT) || 3000;
const isProduction = process.env.NODE_ENV === 'production';

async function startServer() {
  const app = express();
  app.set('trust proxy', true);
  app.disable('x-powered-by');

  // Webhook route MUST receive raw unmodified body bytes for HMAC-SHA256 verification
  app.post(
    '/api/safepay/webhook',
    express.raw({ type: '*/*', limit: '1mb' }),
    async (req: Request, res: Response) => {
      await safepayWebhookHandler(
        {
          method: req.method,
          headers: req.headers,
          body: req.body,
          rawBody: Buffer.isBuffer(req.body) ? req.body : undefined,
        },
        res,
      );
    },
  );

  // JSON parser for standard API routes
  app.use('/api', express.json({ limit: '1mb' }));

  app.post('/api/safepay/create-checkout', async (req: Request, res: Response) => {
    await createCheckoutHandler(
      {
        method: req.method,
        headers: req.headers,
        body: req.body,
      },
      res,
    );
  });

  if (!isProduction) {
    const { createServer: createViteServer } = await import('vite');
    const vite = await createViteServer({
      server: { middlewareMode: true },
      appType: 'spa',
    });
    app.use(vite.middlewares);
  } else {
    const distDir = path.resolve(process.cwd(), 'dist');
    if (fs.existsSync(distDir)) {
      app.use(express.static(distDir));
      app.get('*', (_req: Request, res: Response) => {
        res.sendFile(path.join(distDir, 'index.html'));
      });
    }
  }

  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Funderaa server listening on http://0.0.0.0:${PORT}`);
  });
}

startServer().catch((err) => {
  console.error('Failed to start Funderaa server:', err);
  process.exit(1);
});
