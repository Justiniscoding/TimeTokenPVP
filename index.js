import { randomUUID } from "crypto";
import { WebSocketServer } from "ws";
import { readFileSync } from "fs";
import { createServer } from "https";

function messageToText(event, ...args){
	let text = event;

	for (let i = 0; i < args.length; i++) {
		text += "\n" + args[i];
	}

	return text;
}

function emit(socket, event, ...args) {
	socket.send(messageToText(event, ...args));
}

function publish(socket, group, event, ...args) {
	for(let ws of rooms.get(group) ?? []){
		if(socket != ws){
			ws.send(messageToText(event, ...args))
		}
	}
}

function shout(group, event, ...args) {
	for(let ws of rooms.get(group) ?? []){
		ws.send(messageToText(event, ...args))
	}
}

// const rooms = {};

// interface PlayerPositions {
//	[key: string]: {
//		x: number;
//		y: number;
//		playerNumber: number;
//	};
// }

const players = {};

const clients = new Map();
const rooms = new Map();


// const server = Bun.serve({
// 	fetch(req, server) {
// 		server.upgrade(req, {
// 			data: {
// 				id: randomUUID(),
// 			},
// 		});
// 	},
// 	port: 8080,
// 	hostname: "0.0.0.0",
// 	websocket: {
// 		data: {} as SocketData,
// 		open(ws) {
// 			console.log("connection received from websocket");
// 			// ws.subscribe("findRooms");
//
// 			const playerX = Math.floor(Math.random() * 250);
// 			const playerY = -50;
// 			const playerNumber = Math.floor(Math.random() * 4) + 1;
//
// 			emit(ws, "inGame", playerNumber, playerX, playerY);
//
// 			for (let playerId in players) {
// 				emit(ws, "newPlayer", playerId, players[playerId]?.playerNumber, players[playerId]?.x, players[playerId]?.y,);
// 			}
//
// 			players[ws.data.id] = { x: playerX, y: playerY, playerNumber };
//
// 			ws.subscribe("game");
// 			publish(ws, "game", "newPlayer", ws.data.id, playerNumber, playerX, playerY);
// 		},
// 		message(ws, message) {
// 			if (typeof message !== "string") {
// 				return;
// 			}
//
// 			const messageParts = message.split("\n");
// 			const type = messageParts[0];
// 			const args = messageParts.slice(1);
//
// 			// if(type == "createRoom"){
// 			// 	publish(ws, "findRooms", "createRoom", args[0]);
// 			// 	ws.subscribe(args[0] as string)
// 			// 	rooms.push();
// 			// }else if(type == "joinRoom"){
// 			// 	ws.subscribe(args[0] as string);
// 			// 	ws.unsubscribe("findRooms");
// 			// 	publish(ws, args[0] as string, "gameStart");
// 			// }else if(type == "move"){
// 			// 	publish(ws, ws.subscriptions[0] ?? "", "move", ...args);
// 			// }
//
// 			if (type == "playerMove") {
// 				publish(ws, "game", "playerMove", ws.data.id, ...args);
// 			} else if (type == "hitPlayer") {
// 				const hitClient = clients.get(args[0] as string);
//
// 				if (hitClient) {
// 					emit(hitClient, "hit", ...args.slice(1));
// 				}
// 			}
// 		},
// 		close(ws) {
// 			publish(ws, "game", "playerQuit", ws.data.id);
// 			delete players[ws.data.id];
// 			clients.delete(ws.data.id);
// 		},
// 	},
// });

function joinRoom(ws, roomName){
	if(rooms.has(roomName)){
		rooms.get(roomName)?.push(ws);
	}else{
		rooms.set(roomName, [ws]);
	}
}

function leaveRoom(ws, roomName){
	if(rooms.has(roomName)){
		const roomArray = rooms.get(roomName) ?? [];
		roomArray.splice(roomArray.findIndex(el => el == ws));
	}
}

// interface IdWebSocket extends WebSocket {
//	id: string
// }

const server = createServer({
    cert: readFileSync("./fullchain.pem"),
    key: readFileSync("./privkey.pem")
});

const wss = new WebSocketServer({
    server
});

const roomsSelected = {};
const openRooms = []

wss.on("connection", ws => {
	ws.id = randomUUID();
	clients.set(ws.id, ws);

	console.log("Connection received from " + ws.id);

	joinRoom(ws, "findRooms")

	for(let room of openRooms){
		emit(ws, "createRoom", room);
	}

	// const playerX = Math.floor(Math.random() * 250);
	// const playerY = -50;
	// const playerNumber = Math.floor(Math.random() * 4) + 1;
	//
	// emit(ws, "inGame", playerNumber, playerX, playerY)
	//
	// for(let playerId in players){
	// 	emit(ws, "newPlayer", playerId, players[playerId]?.playerNumber, players[playerId]?.x, players[playerId]?.y);
	// }
	//
	// players[ws.id] = {x: playerX, y: playerY, playerNumber};
	//
	// joinRoom(ws, "game");
	// publish(ws, "game", "newPlayer", ws.id, playerNumber, playerX, playerY);

	ws.on("message", data => {
		const message = data.toString();

		const messageParts = message.split("\n");
		const type = messageParts[0];
		const args = messageParts.slice(1);

		// ------ DUEL LOGIC ---------
		if(type == "createRoom"){
			publish(ws, "findRooms", "createRoom", args[0]);
			leaveRoom(ws, "findRooms");
			joinRoom(ws, args[0]);
			openRooms.push(args[0]);
		}else if(type == "joinRoom"){
			leaveRoom(ws, "findRooms")
			joinRoom(ws, args[0]);
			roomsSelected[args[0]] = [];
			shout(args[0], "selectCharacters", args[0]);
			openRooms.splice(openRooms.findIndex(el => el == args[0]), 1);
		}else if(type == "changeCharacter"){
			publish(ws, args[0], "changeCharacter", args[1]);
		}else if(type == "selectCharacter"){
			roomsSelected[args[0]].push(true);
			publish(ws, args[0], "selectCharacter");

			if(roomsSelected[args[0]].length == 2){
				shout(args[0], "countdown");
			}
		}else if(type == "deselectCharacter"){
			if(roomsSelected[args[0]].length != 0){
				roomsSelected[args[0]].splice(0, 1);
			}

			if(roomsSelected[args[0]].length == 1){
				shout(args[0], "countdownReset");
			}

			publish(ws, args[0], "deselectCharacter");
		}

		// ------ GAME LOGIC -------
		if (type == "playerMove") {
			publish(ws, args[0], "playerMove", ...args.slice(1));
		} else if (type == "hitPlayer") {
			// const hitClient = clients.get(args[0]);

			publish(ws, args[0], "hit", ...args.slice(1));

			// if (hitClient) {
			//              console.log("The hit client is of id " + hitClient);
			//              console.log("Sending hit message with");
			//              console.log(args);
			// 	emit(hitClient, "hit", ...args.slice(1));
			// }
		}else if(type == "lose"){
			publish(ws, args[0], "win");
			rooms.delete(args[0]);
		}
	});

	ws.on("close", () => {
		publish(ws, "game", "playerQuit", ws.id);
		leaveRoom(ws, "game");
		clients.delete(ws.id);
	})
});

server.listen(8080, "0.0.0.0", () => {
    console.log(`Started server on port 8080 with host 0.0.0.0`);
});
