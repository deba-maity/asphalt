// Sample the game's own main thread and preserve phase markers without tracing the desktop.
module.exports=async function profileChapterCpu(page) {
    const session=await page.context().newCDPSession(page);
    await session.send("Profiler.enable");
    await session.send("Profiler.setSamplingInterval",{interval:2000});
    await session.send("Profiler.start");
    return async()=>{
        const {profile}=await session.send("Profiler.stop");
        const marks=await page.evaluate(()=>({marks:window.chapterCpuMarks,now:performance.now()}));
        await session.detach();
        return {profile,...marks};
    };
};
