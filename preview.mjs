// Local launcher for an extracted game kit. The preview serves only built site assets.
import {openMatchServer,Players} from './gunnrd-server.mjs';
import {createReadStream, readdirSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {join,extname} from 'node:path';
const root=fileURLToPath(new URL('./site/',import.meta.url));
const files=new Map();
const types={'.html':'text/html; charset=utf-8','.js':'application/javascript','.bin':'application/octet-stream','.webp':'image/webp','.json':'application/json','.mp3':'audio/mpeg','.png':'image/png','.woff2':'font/woff2'};
for(const path of readdirSync(root,{recursive:true})){
  if(types[extname(path)])files.set('/'+path.replaceAll('\\','/'),join(root,path));
}
const port=Number(process.env.GUNNRD_PREVIEW_PORT||8794);
const host='127.0.0.1:'+port, origin='http://'+host;
function serveLocal(req,res){
  const base=req.url.split('?')[0];
  const file=files.get(base==='/'?'/index.html':base);
  if(req.headers.host!==host || req.method!=='GET'|| !file){res.writeHead(404);res.end();return}
  res.writeHead(200,{'content-type':types[extname(file)],'cache-control':'no-store'});
  createReadStream(file).on('error',()=>res.destroy()).pipe(res);
}
const players=new Players({file:fileURLToPath(new URL('./preview-players.json',import.meta.url)),log:console.warn});
const server=await openMatchServer({port,origins:[origin],players,serveLocal,arena:'yardnew',mode:'tdm'});
console.log('Open '+origin+' in Chrome. A private window can play as a second player.');
console.log('Keep this window open. Press Ctrl+C to stop.');
for(const event of ['SIGINT','SIGTERM'])process.once(event,()=>server.close());
