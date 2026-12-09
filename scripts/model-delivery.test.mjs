import test from "node:test";
import assert from "node:assert/strict";
import {gzipSync} from "node:zlib";
import {decodeModelResponse} from "../src/model-loader.js";

const header=Buffer.from([0x67,0x6c,0x54,0x46,2,0,0,0,12,0,0,0]);
test("models load from a host which serves gzip as ordinary binary",async()=>{
  assert.deepEqual(Buffer.from(await decodeModelResponse(new Response(gzipSync(header)))),header);
});
test("models load after the browser already decoded HTTP content encoding",async()=>{
  const withEncoding=new Response(header,{headers:{"Content-Encoding":"gzip"}});
  assert.deepEqual(Buffer.from(await decodeModelResponse(withEncoding)),header);
});
test("a failed asset response cannot masquerade as a model",async()=>{
  await assert.rejects(decodeModelResponse(new Response("<!doctype html>")),/incomplete/);
});
