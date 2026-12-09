use std::io::{Read, Write};
use std::net::{TcpListener, TcpStream};

const API_VERSIONS: &[u8] = &[0,0,5,0,18,0,0,0,4,0,0,75,0,0,0,0,0,0,1,0,0,0,16,0,0,0,0,0,0,11,0,0,0,0,0,0];

fn serve(mut client: TcpStream) -> std::io::Result<()> {
    loop {
        let mut header = [0u8; 4];
        if let Err(error) = client.read_exact(&mut header) {
            if error.kind() == std::io::ErrorKind::UnexpectedEof { return Ok(()); }
            return Err(error);
        }
        let length = u32::from_be_bytes(header) as usize;
        if !(8..=16 * 1024 * 1024).contains(&length) { return Ok(()); }
        let mut request = vec![0u8; length];
        client.read_exact(&mut request)?;
        let version = i16::from_be_bytes(request[2..4].try_into().unwrap());
        let body = if (0..=4).contains(&version) { API_VERSIONS } else { &[0,35,1,0,0,0,0,0] };
        client.write_all(&((4 + body.len()) as u32).to_be_bytes())?;
        client.write_all(&request[4..8])?;
        client.write_all(body)?;
    }
}

fn main() -> std::io::Result<()> {
    let listener = TcpListener::bind("127.0.0.1:9092")?;
    for client in listener.incoming() {
        if let Err(error) = serve(client?) { eprintln!("Client error: {error}"); }
    }
    Ok(())
}
