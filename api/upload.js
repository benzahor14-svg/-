import { handleUpload } from '@vercel/blob/client';
import { CODE_RE, MAX_BYTES, TTL_DAYS, cleanName } from '../src/shared.js';

// Hands the browser a short-lived token; the file itself goes straight to
// Blob storage, so it is not held to the function's body-size limit.
export async function POST(request) {
  try {
    const body = await request.json();
    if (body.type !== 'blob.generate-client-token') throw new Error('Unexpected event');
    const result = await handleUpload({
      body,
      request,
      onBeforeGenerateToken: async (pathname) => {
        const [root, code, name, ...rest] = pathname.split('/');
        if (root !== 'f' || !CODE_RE.test(code) || !name || name !== cleanName(name) || rest.length) {
          throw new Error('Invalid path');
        }
        return {
          maximumSizeInBytes: MAX_BYTES,
          ttlDays: TTL_DAYS,
          addRandomSuffix: false,
          allowOverwrite: false,
        };
      },
    });
    return Response.json(result);
  } catch (error) {
    console.error(error);
    return Response.json({ error: 'upload rejected' }, { status: 400 });
  }
}
