const finish = new URL("./cinematic/victory-kiss.mp3", import.meta.url).href;
const service = new URL("./cinematic/pit-kiss-contact.mp3", import.meta.url).href;
export const pitReplyAt = 4.03;

// The story and service clocks own playback. A tab switch or a skip must
// never leave a sound playing behind the next shot.
export function kissFoley(atPit = false) {
  const clip = new Audio(atPit ? service : finish);
  const start = atPit ? 3.48 : 12.63;
  const length = atPit ? .53 : 3.04;
  clip.preload = "auto";
  clip.volume = atPit ? .65 : .84;
  let playing = false;

  function pause() {
    if (playing) clip.pause();
    playing = false;
  }
  return {
    pause,
    sync(time, enabled) {
      const age = time - start;
      if (!enabled || document.hidden || age < 0 || age >= length) { pause(); return; }
      if (clip.readyState >= 1 && !clip.seeking && Math.abs(clip.currentTime - age) > .18) {
        clip.currentTime = Math.min(age, clip.duration || length);
      }
      if (!playing) {
        playing = true;
        clip.play().catch(() => {});
      }
    },
  };
}
