const WebSocket = require('ws');
const robot = require('robotjs');

const wss = new WebSocket.Server({ port: 3000 }, () => {
  console.log('WebSocket server running on ws://0.0.0.0:3000');
});

wss.on('connection', (ws, req) => {
  console.log('Client connected:', req.socket.remoteAddress);

  ws.on('message', (message) => {
    try {
      const data = JSON.parse(message);
      handleMessage(data);
    } catch (e) {
      console.error('Invalid message', e, message.toString());
    }
  });

  ws.on('close', () => console.log('Client disconnected'));
  ws.on('error', (err) => console.error('WS error', err));
});

function handleMessage(data) {
  if (!data || !data.type) return;

  const pos = robot.getMousePos();
  const screen = robot.getScreenSize();

  switch (data.type) {
    case 'MOVE':
      const dx = Number(data.dx) || 0;
      const dy = Number(data.dy) || 0;
      let nx = Math.max(0, Math.min(screen.width - 1, pos.x + dx));
      let ny = Math.max(0, Math.min(screen.height - 1, pos.y + dy));
      robot.moveMouse(nx, ny);
      break;

    case 'CLICK':
      robot.mouseClick();
      break;

    case 'DOUBLE_CLICK':
      robot.mouseClick('left', true);
      break;

    case 'RIGHT_CLICK':
      robot.mouseClick('right');
      break;

    case 'SCROLL':
      const dyScroll = Number(data.dy) || 0;
      if (dyScroll !== 0) robot.scrollMouse(0, dyScroll); // instant scroll
      break;

    default:
      break;
  }
}
