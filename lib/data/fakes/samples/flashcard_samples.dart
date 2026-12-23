import '../../models/flashcard.dart';

/// CS6/CS7's deck: "Networking Flashcards", 24 cards on networking basics;
/// the first is the design's DNS card. // sample (the other 23)
const sampleNetworkingDeck = FlashcardDeck(
  id: 'networking-flashcards',
  title: 'Networking Flashcards',
  topic: 'Networking basics',
  cards: [
    Flashcard(
      id: 'dns',
      question: 'What does DNS stand for?',
      hint: 'Think of the full name before you flip.',
      answer: 'Domain Name System',
      explanation:
          'DNS translates human-readable domain names into IP addresses.',
      example: 'DNS helps your device find the server for a website.',
    ),
    Flashcard(
      id: 'ip',
      question: 'What does IP stand for?',
      answer: 'Internet Protocol',
      explanation: 'IP addresses and routes packets between networks.',
      example: '192.168.1.10 is an IPv4 address on a home network.',
    ),
    Flashcard(
      id: 'lan',
      question: 'What is a LAN?',
      answer: 'Local Area Network',
      explanation: 'A network that covers a small area, like a lab or a home.',
      example: 'The computers in a school lab share one LAN.',
    ),
    Flashcard(
      id: 'wan',
      question: 'What is a WAN?',
      answer: 'Wide Area Network',
      explanation: 'A network that links LANs across cities or countries.',
      example: 'The internet is the largest WAN.',
    ),
    Flashcard(
      id: 'router',
      question: 'What does a router do?',
      answer: 'Forwards packets between networks',
      explanation: 'It reads each packet’s IP address and picks a path.',
      example: 'Your home router links your Wi-Fi to your provider.',
    ),
    Flashcard(
      id: 'switch',
      question: 'What does a switch do?',
      answer: 'Connects devices within one network',
      explanation: 'It sends each frame only to the port of its MAC address.',
      example: 'Lab PCs plug into a switch on the wall.',
    ),
    Flashcard(
      id: 'mac',
      question: 'What is a MAC address?',
      answer: 'A network card’s hardware address',
      explanation: 'A unique 48-bit identifier burned into each interface.',
      example: '00:1A:2B:3C:4D:5E',
    ),
    Flashcard(
      id: 'dhcp',
      question: 'What does DHCP do?',
      answer: 'Hands out IP addresses automatically',
      explanation: 'Dynamic Host Configuration Protocol leases addresses.',
      example: 'Your phone gets an address when it joins Wi-Fi.',
    ),
    Flashcard(
      id: 'http',
      question: 'What does HTTP stand for?',
      answer: 'Hypertext Transfer Protocol',
      explanation: 'The protocol browsers use to fetch web pages.',
      example: 'http://example.com',
    ),
    Flashcard(
      id: 'https',
      question: 'What does the S in HTTPS add?',
      answer: 'Security (encryption with TLS)',
      explanation: 'HTTPS encrypts the traffic between browser and server.',
      example: 'The padlock in the address bar.',
    ),
    Flashcard(
      id: 'tcp',
      question: 'What does TCP guarantee?',
      answer: 'Reliable, ordered delivery',
      explanation: 'TCP resends lost segments and keeps them in order.',
      example: 'Downloading a file uses TCP.',
    ),
    Flashcard(
      id: 'udp',
      question: 'Why use UDP instead of TCP?',
      answer: 'Lower delay, no resending',
      explanation: 'UDP skips the checks, so it suits live traffic.',
      example: 'Video calls and online games often use UDP.',
    ),
    Flashcard(
      id: 'port-80',
      question: 'Which port does HTTP use by default?',
      answer: 'Port 80',
      explanation: 'HTTPS uses port 443.',
    ),
    Flashcard(
      id: 'osi',
      question: 'How many layers does the OSI model have?',
      answer: 'Seven',
      explanation:
          'Physical, Data Link, Network, Transport, Session, Presentation, '
          'Application.',
    ),
    Flashcard(
      id: 'osi-3',
      question: 'Which OSI layer routes packets?',
      answer: 'Layer 3, Network',
      explanation: 'Routers work at the Network layer.',
    ),
    Flashcard(
      id: 'osi-2',
      question: 'Which OSI layer uses MAC addresses?',
      answer: 'Layer 2, Data Link',
      explanation: 'Switches work at the Data Link layer.',
    ),
    Flashcard(
      id: 'bandwidth',
      question: 'What is bandwidth?',
      answer: 'How much data a link carries per second',
      explanation: 'Measured in bits per second, like 100 Mbps.',
    ),
    Flashcard(
      id: 'latency',
      question: 'What is latency?',
      answer: 'The delay before data arrives',
      explanation: 'Measured in milliseconds; ping shows it.',
    ),
    Flashcard(
      id: 'firewall',
      question: 'What does a firewall do?',
      answer: 'Filters traffic by rules',
      explanation: 'It allows or blocks connections to protect a network.',
    ),
    Flashcard(
      id: 'ipv6',
      question: 'How long is an IPv6 address?',
      answer: '128 bits',
      explanation: 'IPv4 addresses are 32 bits.',
    ),
    Flashcard(
      id: 'subnet',
      question: 'What is a subnet mask for?',
      answer: 'Splitting the network and host parts of an IP',
      explanation: '255.255.255.0 keeps the first three numbers as network.',
    ),
    Flashcard(
      id: 'gateway',
      question: 'What is a default gateway?',
      answer: 'The router a device sends outside traffic to',
      explanation: 'Usually the router’s address on the LAN.',
    ),
    Flashcard(
      id: 'ping',
      question: 'What does the ping command test?',
      answer: 'Whether a host answers, and how fast',
      explanation: 'It sends ICMP echo requests.',
    ),
    Flashcard(
      id: 'wifi',
      question: 'Which standard family is Wi-Fi?',
      answer: 'IEEE 802.11',
      explanation: '802.11ac and 802.11ax are common today.',
    ),
  ],
);

/// "Hardware Flashcards" (ITE13, 30 cards): a second deck, so a material
/// that is not the design's opens its own cards. // sample
const sampleHardwareDeck = FlashcardDeck(
  id: 'hardware-flashcards',
  title: 'Hardware Flashcards',
  topic: 'Computer hardware',
  cards: [
    Flashcard(
      id: 'cpu',
      question: 'What does the CPU do?',
      answer: 'Executes program instructions',
      explanation:
          'The central processing unit fetches, decodes and runs each instruction.',
      example: 'Opening an app makes the CPU run its code.',
    ),
    Flashcard(
      id: 'ram',
      question: 'What is RAM for?',
      answer: 'Holding data the computer is using now',
      explanation:
          'Random-access memory is fast but loses its contents when the power goes off.',
      example: 'An open document sits in RAM until you save it.',
    ),
    Flashcard(
      id: 'rom',
      question: 'What is ROM?',
      answer: 'Read-only memory',
      explanation:
          'It keeps firmware that starts the computer, even without power.',
      example: 'The BIOS or UEFI chip on a motherboard.',
    ),
    Flashcard(
      id: 'motherboard',
      question: 'What is the motherboard?',
      answer: 'The main circuit board',
      explanation: 'It connects the CPU, memory, storage and expansion cards.',
    ),
    Flashcard(
      id: 'gpu',
      question: 'What does a GPU do?',
      answer: 'Draws images and video',
      explanation:
          'The graphics processing unit runs many small calculations in parallel.',
      example: 'Games and video editors lean on the GPU.',
    ),
    Flashcard(
      id: 'psu',
      question: 'What does the PSU do?',
      answer: 'Supplies power to the parts',
      explanation:
          'The power supply unit turns wall AC into the DC voltages the parts need.',
    ),
    Flashcard(
      id: 'hdd',
      question: 'How does an HDD store data?',
      answer: 'On spinning magnetic platters',
      explanation:
          'A read/write head moves over the platters, so it is slower than an SSD.',
    ),
    Flashcard(
      id: 'ssd',
      question: 'Why is an SSD faster than an HDD?',
      answer: 'It has no moving parts',
      explanation: 'Solid-state drives store data in flash memory chips.',
      example: 'Booting from an SSD takes seconds.',
    ),
    Flashcard(
      id: 'cache',
      question: 'What is CPU cache?',
      answer: 'Small, very fast memory inside the CPU',
      explanation: 'It keeps the data the CPU needs next close at hand.',
    ),
    Flashcard(
      id: 'clock-speed',
      question: 'What does clock speed measure?',
      answer: 'Cycles per second of the CPU',
      explanation: 'Measured in gigahertz (GHz); one GHz is a billion cycles.',
      example: 'A 3.5 GHz CPU ticks 3.5 billion times a second.',
    ),
    Flashcard(
      id: 'core',
      question: 'What is a CPU core?',
      answer: 'One processing unit inside the CPU',
      explanation: 'More cores let the CPU run more tasks at once.',
      example: 'A quad-core CPU has four.',
    ),
    Flashcard(
      id: 'bit',
      question: 'What is a bit?',
      answer: 'A single binary digit, 0 or 1',
      explanation: 'The smallest unit of data a computer stores.',
    ),
    Flashcard(
      id: 'byte',
      question: 'How many bits make a byte?',
      answer: 'Eight',
      explanation: 'A byte can store one of 256 values.',
      example: 'The letter A is one byte in ASCII.',
    ),
    Flashcard(
      id: 'input',
      question: 'What is an input device?',
      answer: 'A device that sends data into the computer',
      example: 'Keyboard, mouse, microphone, scanner.',
    ),
    Flashcard(
      id: 'output',
      question: 'What is an output device?',
      answer: 'A device that shows or plays results',
      example: 'Monitor, printer, speakers.',
    ),
    Flashcard(
      id: 'storage',
      question: 'What does a storage device do?',
      answer: 'Keeps data when the power is off',
      explanation: 'Also called secondary storage.',
      example: 'A USB flash drive.',
    ),
    Flashcard(
      id: 'usb',
      question: 'What does USB stand for?',
      answer: 'Universal Serial Bus',
      explanation: 'A standard port for connecting devices and charging them.',
    ),
    Flashcard(
      id: 'bios',
      question: 'What does the BIOS or UEFI do?',
      answer: 'Starts the hardware and loads the OS',
      explanation: 'Firmware that checks the parts at power-on (POST).',
    ),
    Flashcard(
      id: 'post',
      question: 'What is POST?',
      answer: 'Power-On Self-Test',
      explanation:
          'The firmware checks the hardware every time the computer starts.',
      example: 'Beep codes report a failed POST.',
    ),
    Flashcard(
      id: 'heatsink',
      question: 'What is a heat sink for?',
      answer: 'Drawing heat away from a chip',
      explanation: 'Metal fins spread the heat so a fan can blow it away.',
    ),
    Flashcard(
      id: 'thermal-paste',
      question: 'Why apply thermal paste?',
      answer: 'To fill gaps between the CPU and cooler',
      explanation: 'It moves heat better than the air it replaces.',
    ),
    Flashcard(
      id: 'expansion',
      question: 'What is an expansion slot?',
      answer: 'A slot for adding cards to the motherboard',
      explanation: 'Most are PCI Express (PCIe) today.',
      example: 'A graphics card goes in a PCIe x16 slot.',
    ),
    Flashcard(
      id: 'nic',
      question: 'What is a NIC?',
      answer: 'Network interface card',
      explanation: 'It connects the computer to a network, wired or wireless.',
    ),
    Flashcard(
      id: 'firmware',
      question: 'What is firmware?',
      answer: 'Software stored on a hardware chip',
      explanation: 'It controls the device at a low level.',
      example: 'Router and printer updates are firmware updates.',
    ),
    Flashcard(
      id: 'driver',
      question: 'What does a device driver do?',
      answer: 'Lets the OS talk to a device',
      explanation: 'Each piece of hardware needs a driver the OS understands.',
      example: 'Installing a printer adds its driver.',
    ),
    Flashcard(
      id: 'peripheral',
      question: 'What is a peripheral?',
      answer: 'A device connected outside the main unit',
      example: 'A webcam or an external drive.',
    ),
    Flashcard(
      id: 'volatile',
      question: 'What is volatile memory?',
      answer: 'Memory that is cleared when power is lost',
      explanation: 'RAM is volatile; storage drives are not.',
    ),
    Flashcard(
      id: 'form-factor',
      question: 'What does a form factor describe?',
      answer: 'The size and shape of a part',
      explanation: 'Parts must share a form factor to fit together.',
      example: 'ATX and micro-ATX motherboards.',
    ),
    Flashcard(
      id: 'ups',
      question: 'What does a UPS do?',
      answer: 'Keeps power on during an outage',
      explanation:
          'An uninterruptible power supply runs on a battery long enough to shut down safely.',
    ),
    Flashcard(
      id: 'ipo',
      question: 'What is the IPO cycle?',
      answer: 'Input, process, output',
      explanation: 'Every computer task follows it, with storage alongside.',
      example: 'Typing a letter: key press, CPU work, the letter on screen.',
    ),
  ],
);

/// Every sample deck, the one studied last first: the Flashcards tool (92)
/// opens Networking, as CS6 shows.
const sampleDecks = [sampleNetworkingDeck, sampleHardwareDeck];

/// The cards "Create flashcards" (CP4) makes from a reviewer: Computer
/// Basics' key terms, CPU and RAM first as CP5 shows them, then eight more.
/// // sample (the eight after CPU and RAM)
const sampleGeneratedCards = [
  Flashcard(
    id: 'cpu',
    question: 'CPU',
    answer: 'The processor that executes instructions.',
  ),
  Flashcard(
    id: 'ram',
    question: 'RAM',
    answer: 'Temporary memory for data in use.',
  ),
  Flashcard(
    id: 'storage',
    question: 'Storage',
    answer: 'Keeps files and programs when the power is off.',
  ),
  Flashcard(
    id: 'input-device',
    question: 'Input device',
    answer: 'Sends data into the computer, like a keyboard or mouse.',
  ),
  Flashcard(
    id: 'output-device',
    question: 'Output device',
    answer: 'Shows or plays results, like a monitor or speakers.',
  ),
  Flashcard(
    id: 'motherboard',
    question: 'Motherboard',
    answer: 'The main board that connects every part of the computer.',
  ),
  Flashcard(
    id: 'operating-system',
    question: 'Operating system',
    answer: 'Software that manages the hardware and runs other programs.',
  ),
  Flashcard(
    id: 'software',
    question: 'Software',
    answer: 'Programs and instructions that tell the hardware what to do.',
  ),
  Flashcard(
    id: 'hardware',
    question: 'Hardware',
    answer: 'The physical parts of a computer you can touch.',
  ),
  Flashcard(
    id: 'peripheral',
    question: 'Peripheral',
    answer: 'A device connected to the computer from outside, like a printer.',
  ),
];

/// A friend's deck, shared by link (D-43): Ara Dela Cruz's "Operating
/// System Terms". Served by id, never listed in the student's decks.
const sampleOsTermsDeck = FlashcardDeck(
  id: 'os-terms-flashcards',
  title: 'Operating System Terms',
  topic: 'Operating systems',
  cards: [
    Flashcard(
      id: 'kernel',
      question: 'What is the kernel?',
      answer: 'The core of the operating system',
      explanation:
          'It manages memory, processes and devices for every other program.',
    ),
    Flashcard(
      id: 'process',
      question: 'What is a process?',
      answer: 'A program while it runs',
      explanation: 'Each process has its own memory and its own state.',
    ),
    Flashcard(
      id: 'thread',
      question: 'What is a thread?',
      answer: 'One path of work inside a process',
      explanation: 'Threads of one process share its memory.',
    ),
    Flashcard(
      id: 'virtual-memory',
      question: 'What is virtual memory?',
      answer: 'Disk space used as if it were RAM',
      explanation: 'It lets programs use more memory than the RAM holds.',
    ),
    Flashcard(
      id: 'driver',
      question: 'What does a device driver do?',
      answer: 'Lets the OS talk to a piece of hardware',
      explanation: 'A printer needs its driver before the OS can print.',
    ),
    Flashcard(
      id: 'file-system',
      question: 'What is a file system?',
      answer: 'How files are named, stored and found on a disk',
      explanation: 'NTFS and ext4 are file systems.',
    ),
  ],
);

/// Decks others share with the student by link: opened by id only.
const sharedDecks = [sampleOsTermsDeck];
