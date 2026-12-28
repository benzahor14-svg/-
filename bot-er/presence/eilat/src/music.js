// נגן: מנגן קובצי שמע שמעלים לדיסקורד
import { AudioPlayerStatus, VoiceConnectionStatus, createAudioPlayer, createAudioResource, entersState, getVoiceConnection, joinVoiceChannel } from '@discordjs/voice';

const rooms = new Map(); // guildId -> { player, queue }

function next(guildId) {
  const room = rooms.get(guildId);
  const song = room?.queue.shift();
  if (!song) return stop(guildId);
  room.player.play(createAudioResource(song.url));
}

export async function play(voiceChannel, song) {
  const guildId = voiceChannel.guild.id;
  let room = rooms.get(guildId);
  if (!room) {
    const connection = joinVoiceChannel({ channelId: voiceChannel.id, guildId, adapterCreator: voiceChannel.guild.voiceAdapterCreator });
    try {
      await entersState(connection, VoiceConnectionStatus.Ready, 20_000);
    } catch (e) {
      connection.destroy();
      throw e;
    }
    room = { player: createAudioPlayer(), queue: [] };
    rooms.set(guildId, room);
    connection.subscribe(room.player);
    connection.on(VoiceConnectionStatus.Disconnected, () => stop(guildId));
    room.player.on(AudioPlayerStatus.Idle, () => next(guildId));
    room.player.on('error', (e) => console.error('music:', e.message));
  }
  room.queue.push(song);
  if (room.player.state.status === AudioPlayerStatus.Idle && room.queue.length === 1) next(guildId);
  return room.queue.length;
}
export function skip(guildId) {
  const room = rooms.get(guildId);
  room?.player.stop(true);
  return !!room;
}
export function stop(guildId) {
  const had = rooms.delete(guildId);
  const connection = getVoiceConnection(guildId);
  if (connection && connection.state.status !== VoiceConnectionStatus.Destroyed) connection.destroy();
  return had;
}
