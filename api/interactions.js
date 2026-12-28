import { waitUntil } from '@vercel/functions';
import { handleRequest } from '../src/http.js';

export const POST = (request) => handleRequest(request, {
  publicKey: process.env.DISCORD_PUBLIC_KEY, token: process.env.DISCORD_TOKEN, background: waitUntil,
});
